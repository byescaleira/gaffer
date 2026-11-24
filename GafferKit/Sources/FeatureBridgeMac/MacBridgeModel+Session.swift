#if os(macOS)
    import Foundation
    import GafferDomain

    extension MacBridgeModel {
        func run(_ iPhone: DiscoveredIPhone) async {
            var reconnecting = false
            var retries = 0
            while true {
                let end = await session(with: iPhone, reconnecting: reconnecting)
                if Task.isCancelled || end == .closedByMac {
                    await finish(.closedByMac, name: iPhone.name)
                    return
                }
                if end == .dropped {
                    reconnecting = true
                    retries = 0
                    phase = .reconnecting(iPhone.name)
                    await unmount(force: true)
                } else if reconnecting && end.isRetryable {
                    retries += 1
                    guard retries < timing.reconnectAttempts else {
                        await finish(.lost, name: iPhone.name)
                        return
                    }
                } else {
                    await finish(end, name: iPhone.name)
                    return
                }
                guard (try? await Task.sleep(for: timing.reconnectInterval)) != nil else {
                    await finish(.closedByMac, name: iPhone.name)
                    return
                }
            }
        }

        func session(with iPhone: DiscoveredIPhone, reconnecting: Bool) async -> SessionEnd {
            if !reconnecting { phase = .connecting(iPhone.name) }
            guard let link = try? await network.connect(to: iPhone) else { return .unreachable }
            guard !Task.isCancelled else {
                link.close()
                return .closedByMac
            }
            self.link = link
            closingByMac = false
            pairingExpired = false
            defer {
                link.close()
                if self.link === link { self.link = nil }
            }
            let macHalf = PairingCode.randomHalf()
            do {
                try await link.send(.hello(macID: macID, macName: macName, macHalf: macHalf))
            } catch {
                return .unreachable
            }
            let timeout = reconnecting ? timing.reconnectInterval : timing.pairingTimeout
            let timer = expiry(of: link, after: timeout)
            defer { timer.cancel() }
            var mounted = false
            do {
                for try await message in link.messages {
                    switch message {
                    case .code(let name, let iPhoneHalf):
                        guard !reconnecting else { continue }
                        phase = .pairing(
                            PairingPrompt(
                                code: PairingCode.code(iPhoneHalf: iPhoneHalf, macHalf: macHalf),
                                iPhoneName: name,
                                expiresAt: now().addingTimeInterval(PairingRequest.lifetime)))
                    case .allowed(let port, let exportPath):
                        timer.cancel()
                        remember(iPhone, name: iPhone.name)
                        let result = await mount(
                            host: link.host, port: port, exportPath: exportPath,
                            iPhoneName: iPhone.name, reconnecting: reconnecting)
                        guard result.succeeded else {
                            try? await link.send(.bye)
                            return .mountFailed(result.status)
                        }
                        mounted = true
                    case .declined:
                        return .declined
                    case .bye:
                        return .stoppedByIPhone
                    case .hello:
                        continue
                    }
                }
            } catch {
                return closingByMac ? .closedByMac : (mounted ? .dropped : .unreachable)
            }
            if closingByMac { return .closedByMac }
            if mounted { return .dropped }
            return pairingExpired ? .expired : .unreachable
        }

        func finish(_ end: SessionEnd, name: String) async {
            stopRefreshing()
            switch end {
            case .closedByMac:
                await unmount(force: false)
            case .declined:
                notice = .declined(name)
                heldBack = true
            case .expired:
                notice = .expired
                heldBack = true
            case .stoppedByIPhone:
                await unmount(force: true)
                notice = .iPhoneStopped(name)
            case .unreachable:
                notice = .unreachable(name)
            case .dropped, .lost:
                await unmount(force: true)
                notice = .lost(name)
            case .mountFailed(let status):
                notice = .mountFailed(status)
            }
            clearDrive()
            phase = .idle
        }

        func connectionDropped() {
            guard let link else { return }
            link.close()
        }

        private func expiry(of link: any BridgeLink, after delay: Duration) -> Task<Void, Never> {
            Task { [weak self] in
                guard (try? await Task.sleep(for: delay)) != nil else { return }
                self?.pairingExpired = true
                link.close()
            }
        }

        private func clearDrive() {
            space = nil
            readSpeed = nil
            reels = []
            macDiskChange = 0
            baseline = nil
            resolvePrepared = false
        }
    }
#endif
