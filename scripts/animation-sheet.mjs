import { createServer } from "node:http";
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { dirname, extname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const output = resolve(process.argv[2] ?? join(here, "..", "docs", "evidence"));
const port = Number(process.argv[3] ?? 8765);
const types = { ".html": "text/html", ".json": "application/json", ".js": "text/javascript" };

await mkdir(output, { recursive: true });

createServer(async (request, response) => {
  const url = new URL(request.url, "http://localhost");
  if (request.method === "POST" && url.pathname === "/save") {
    const chunks = [];
    for await (const chunk of request) chunks.push(chunk);
    const name = (url.searchParams.get("name") ?? "sheet").replace(/[^a-z0-9-]/gi, "");
    await writeFile(join(output, name + ".png"), Buffer.from(Buffer.concat(chunks).toString(), "base64"));
    response.end("saved");
    return;
  }
  const file = join(here, decodeURIComponent(url.pathname).replace(/\.\./g, ""));
  try {
    const body = await readFile(file);
    response.writeHead(200, { "content-type": types[extname(file)] ?? "application/octet-stream" });
    response.end(body);
  } catch {
    response.writeHead(404);
    response.end();
  }
}).listen(port, "127.0.0.1", () => {
  console.log(`http://127.0.0.1:${port}/animation-sheet.html?names=<a,b>&frames=30,100,180,250&out=<name> -> ${output}`);
});
