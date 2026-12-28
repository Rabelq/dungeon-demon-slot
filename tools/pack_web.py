"""Готовит веб-сборку для страницы claude.ai, которая не отдаёт .pck.

Запуск: python3 tools/pack_web.py build/web <новая папка>
Данные игры кладутся в game.json как текст, index.html читает их оттуда.
Ссылка с #monsters открывает сразу тестовую сцену этой части, так же #slot, #squad и #hideout.
"""
import base64
import json
import pathlib
import shutil
import sys

LOADER = """<script>
// Просмотрщик не отдаёт бинарные файлы, поэтому данные игры лежат в game.json как текст.
const realFetch = window.fetch.bind(window);
window.fetch = async (what, options) => {
	if (!String(what.url || what).endsWith('index.pck')) return realFetch(what, options);
	const { pack } = await (await realFetch('game.json')).json();
	return new Response(Uint8Array.from(atob(pack), (c) => c.charCodeAt(0)));
};
</script>
"""
SCENE = """
const part = location.hash.slice(1);
if (['slot', 'monsters', 'squad', 'hideout'].includes(part)) GODOT_CONFIG.args = [`res://${part}/${part}_test.tscn`];
"""
START = "const engine = new Engine(GODOT_CONFIG);"
ENGINE = '<script src="index.js"></script>'

source, target = map(pathlib.Path, sys.argv[1:])
shutil.copytree(source, target)
pack = target / "index.pck"
(target / "game.json").write_text(json.dumps({"pack": base64.b64encode(pack.read_bytes()).decode()}))
pack.unlink()

page = target / "index.html"
html = page.read_text()
if html.count(ENGINE) != 1:
    sys.exit("В index.html не найдена загрузка движка, шаблон Godot изменился")
html = html.replace(ENGINE, LOADER + ENGINE)
if html.count(START) != 1:
    sys.exit("В index.html не найден запуск движка, шаблон Godot изменился")
html = html.replace(START, SCENE + START)
html = html.replace('"ensureCrossOriginIsolationHeaders":true', '"ensureCrossOriginIsolationHeaders":false')
page.write_text(html)
