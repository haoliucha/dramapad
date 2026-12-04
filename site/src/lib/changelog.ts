// 更新记录以仓库根目录的 CHANGELOG.md 为准（GitHub Release 的说明也取自它）。
import { readFileSync } from "node:fs";
import { join } from "node:path";

export interface Entry { version: string; date: string; summary: string; items: string[] }

export function changelog(): Entry[] {
	const text = readFileSync(join(process.cwd(), "..", "CHANGELOG.md"), "utf8");
	return text.split(/^## /m).slice(1).map((block) => {
		const [head, ...rest] = block.split("\n");
		const [version, date] = head.split("·").map((s) => s.trim());
		const lines = rest.map((l) => l.trim()).filter(Boolean);
		return {
			version,
			date,
			summary: lines.filter((l) => !l.startsWith("- ")).join(" "),
			items: lines.filter((l) => l.startsWith("- ")).map((l) => l.slice(2)),
		};
	});
}
