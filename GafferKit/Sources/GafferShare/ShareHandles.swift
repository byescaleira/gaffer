import Darwin
import Foundation

public actor ShareHandles {
    public nonisolated let root: String
    private nonisolated let realRoot: String
    public nonisolated static let rootHandle = encode(1)
    public nonisolated static var defaultStorage: URL {
        URL.applicationSupportDirectory.appending(path: "GafferShare/handles.json")
    }
    private var paths: [UInt64: String] = [1: ""]
    private var ids: [String: UInt64] = ["": 1]
    private var nextID: UInt64 = 2
    private let storage: URL?
    private var saveScheduled = false

    public init(root: URL, storage: URL? = nil) {
        let rootPath = root.standardizedFileURL.path(percentEncoded: false)
        self.root = rootPath
        realRoot = Self.realPath(rootPath) ?? rootPath
        self.storage = storage
        guard let storage, let table = HandleTable.load(from: storage) else { return }
        for (key, relative) in table.paths {
            guard let id = UInt64(key) else { continue }
            paths[id] = relative
            ids[relative] = id
        }
        nextID = max(table.nextID, 2)
    }

    public func save() {
        saveScheduled = false
        guard let storage else { return }
        let table = HandleTable(
            nextID: nextID,
            paths: Dictionary(uniqueKeysWithValues: paths.map { (String($0.key), $0.value) }))
        table.write(to: storage)
    }

    private func scheduleSave() {
        guard storage != nil, !saveScheduled else { return }
        saveScheduled = true
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            await self?.save()
        }
    }

    public func path(for handle: Data) throws(NFSStatus) -> String {
        guard let id = Self.decode(handle) else { throw .badHandle }
        guard let relative = paths[id] else { throw .stale }
        return try contained(relative)
    }

    public func child(of directory: Data, named name: String) throws(NFSStatus) -> (
        handle: Data, path: String
    ) {
        guard let id = Self.decode(directory) else { throw .badHandle }
        guard let parent = paths[id] else { throw .stale }
        let relative = try Self.join(parent, name)
        let path = try contained(relative)
        return (handle(forRelative: relative), path)
    }

    public func renamed(from directory: Data, _ name: String, to target: Data, _ newName: String)
        throws(NFSStatus) -> (source: String, destination: String)
    {
        guard let sourceID = Self.decode(directory), let targetID = Self.decode(target) else {
            throw .badHandle
        }
        guard let sourceParent = paths[sourceID], let targetParent = paths[targetID] else {
            throw .stale
        }
        let source = try Self.join(sourceParent, name)
        let destination = try Self.join(targetParent, newName)
        return (try contained(source), try contained(destination))
    }

    public func moved(from source: String, to destination: String) {
        let from = relative(source)
        let to = relative(destination)
        forget(to)
        for (path, id) in ids where path == from || path.hasPrefix(from + "/") {
            let moved = to + path.dropFirst(from.count)
            ids[path] = nil
            ids[moved] = id
            paths[id] = moved
        }
        scheduleSave()
    }

    public func removed(_ path: String) {
        forget(relative(path))
    }

    private func forget(_ relative: String) {
        for (path, id) in ids where path == relative || path.hasPrefix(relative + "/") {
            ids[path] = nil
            paths[id] = nil
        }
        scheduleSave()
    }

    private func contained(_ relative: String) throws(NFSStatus) -> String {
        let path = absolute(relative)
        guard !relative.isEmpty else { return path }
        guard let parent = Self.realPath((path as NSString).deletingLastPathComponent) else {
            throw .noEntry
        }
        guard parent == realRoot || parent.hasPrefix(realRoot + "/") else { throw .access }
        return path
    }

    nonisolated static func realPath(_ path: String) -> String? {
        guard let resolved = realpath(path, nil) else { return nil }
        defer { free(resolved) }
        return String(cString: resolved)
    }

    private func handle(forRelative relative: String) -> Data {
        if let id = ids[relative] { return Self.encode(id) }
        let id = nextID
        nextID += 1
        ids[relative] = id
        paths[id] = relative
        scheduleSave()
        return Self.encode(id)
    }

    private func absolute(_ relative: String) -> String {
        relative.isEmpty ? root : root + "/" + relative
    }

    private func relative(_ absolute: String) -> String {
        guard absolute.count > root.count else { return "" }
        return String(absolute.dropFirst(root.count + 1))
    }

    static func join(_ parent: String, _ name: String) throws(NFSStatus) -> String {
        switch name {
        case ".": return parent
        case "..":
            guard let slash = parent.lastIndex(of: "/") else { return "" }
            return String(parent[..<slash])
        default:
            guard !name.isEmpty, !name.contains("/"), !name.contains("\0") else {
                throw .invalid
            }
            guard name.utf8.count <= 255 else { throw .nameTooLong }
            return parent.isEmpty ? name : parent + "/" + name
        }
    }

    static func encode(_ id: UInt64) -> Data {
        var writer = XDRWriter()
        writer.uint64(id)
        return writer.data
    }

    static func decode(_ handle: Data) -> UInt64? {
        guard handle.count == 8 else { return nil }
        var reader = XDRReader(handle)
        return try? reader.uint64()
    }
}

struct HandleTable: Codable {
    let nextID: UInt64
    let paths: [String: String]

    static func load(from url: URL) -> HandleTable? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(HandleTable.self, from: data)
    }

    func write(to url: URL) {
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(self).write(to: url, options: .atomic)
        var folder = url.deletingLastPathComponent()
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? folder.setResourceValues(values)
    }
}
