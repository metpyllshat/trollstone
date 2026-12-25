#!/usr/bin/env bash
# =============================================================================
# check.sh — проверка проекта Trollstone без GUI.
# Две проверки из AGENTS.md: редакторный импорт и логические тесты.
#
# Использование:
#   tools/check.sh            # все проверки
#   tools/check.sh import     # только импорт (сцены, шейдеры, ресурсы)
#   tools/check.sh logic      # только логические тесты
#   tools/check.sh ui         # UI-тесты боя (сцены, клики, ввод)
#   tools/check.sh fx         # проверка анимаций, снарядов и попапов
#   tools/check.sh media      # звук, заглушки карт, профиль и порядок экранов
#
# Движок берётся по порядку:
#   1. $GODOT_BIN
#   2. кэш распакованного движка (по умолчанию /tmp/trollstone-godot/godot)
#   3. Godot_v4.8-stable_linux.x86_64.zip из ветки main этого репозитория
# Бинарник никогда не попадает в рабочее дерево git.
# =============================================================================
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ZIP_NAME="Godot_v4.8-stable_linux.x86_64.zip"
CACHE="${GODOT_CACHE:-${TMPDIR:-/tmp}/trollstone-godot}"
BIN="${GODOT_BIN:-$CACHE/godot}"
LOG_DIR="$CACHE/logs"
MODE="${1:-all}"

log() { printf '\033[36m[check]\033[0m %s\n' "$*"; }
fail() { printf '\033[31m[FAIL]\033[0m %s\n' "$*"; }

resolve_engine() {
	if [ -x "$BIN" ]; then return 0; fi
	if [ -z "${GODOT_BIN:-}" ] && [ -x "$CACHE/godot" ]; then BIN="$CACHE/godot"; return 0; fi
	mkdir -p "$CACHE"

	# Забираем zip из git-объекта, если он уже скачан, иначе — из origin/main.
	local zip="$CACHE/$ZIP_NAME"
	if [ ! -f "$zip" ]; then
		log "Движка нет в кэше, беру $ZIP_NAME из репозитория..."
		if ! git -C "$ROOT" cat-file -e "refs/remotes/origin/main:$ZIP_NAME" 2>/dev/null; then
			git -C "$ROOT" fetch --depth=1 origin main >/dev/null 2>&1 || {
				fail "Не удалось получить origin/main. Скачай zip вручную и положи в $CACHE/"; return 1; }
		fi
		git -C "$ROOT" show "refs/remotes/origin/main:$ZIP_NAME" > "$zip" || return 1
	fi

	log "Распаковываю движок в $CACHE ..."
	unzip -o -q "$zip" -d "$CACHE" || { fail "zip повреждён"; return 1; }
	local extracted
	extracted="$(find "$CACHE" -maxdepth 1 -name 'Godot_v4.8-stable_linux.x86_64' -type f | head -1)"
	[ -n "$extracted" ] || { fail "в архиве нет бинарника"; return 1; }
	mv -f "$extracted" "$CACHE/godot"
	chmod +x "$CACHE/godot"
	BIN="$CACHE/godot"
}

check_import() {
	local log="$LOG_DIR/import.log"
	log "Проверка импорта: сцены, шейдеры, ресурсы..."
	# Первый проход прогревает кэш классов: на холодном .godot Godot 4.8
	# иногда ругается на циклические автолоады (CardDB/GameData). Второй
	# проход — авторитетный, по нему и судим.
	"$BIN" --headless --editor --path "$ROOT" --quit > "$LOG_DIR/import-warm.log" 2>&1
	"$BIN" --headless --editor --path "$ROOT" --quit > "$log" 2>&1
	local code=$?
	local problems
	problems="$(grep -nE 'ERROR|SCRIPT ERROR|Parse Error|Failed to load|Condition ".*" is true' "$log")"
	if [ $code -ne 0 ] || [ -n "$problems" ]; then
		fail "импорт/редакторная загрузка: код $code"
		printf '%s\n' "$problems" | head -40
		return 1
	fi
	log "импорт: чисто"
}

check_logic() {
	local log="$LOG_DIR/logic.log"
	log "Логические тесты: scenes/test.tscn ..."
	"$BIN" --headless --path "$ROOT" --scene res://scenes/test.tscn > "$log" 2>&1
	local code=$?
	if [ $code -ne 0 ] || ! grep -q "LOGIC TESTS PASSED" "$log"; then
		fail "логические тесты: код $code"
		grep -nE 'ERROR|SCRIPT ERROR|FAIL|Failed' "$log" | head -40
		tail -20 "$log"
		return 1
	fi
	grep -E "CARD REGISTRY|MATCHES|CARD SCENARIOS|LOGIC TESTS PASSED" "$log"
}

check_fx() {
	local log="$LOG_DIR/fx.log"
	log "Анимации боя: scenes/test_battle_fx.tscn ..."
	"$BIN" --headless --path "$ROOT" --scene res://scenes/test_battle_fx.tscn > "$log" 2>&1
	local code=$?
	if [ $code -ne 0 ] || ! grep -q "BATTLE FX" "$log"; then
		fail "анимации боя: код $code"
		grep -nE "ERROR: |SCRIPT ERROR" "$log" | head -40
		return 1
	fi
	if grep -qE "ERROR: " "$log"; then
		fail "анимации боя: ошибки в рантайме"
		grep -E "ERROR: " "$log" | head -20
		return 1
	fi
	grep -E "BATTLE FX" "$log"
}

check_ui() {
	local log="$LOG_DIR/ui.log"
	log "UI-тесты боя: scenes/test_battle.tscn ..."
	"$BIN" --headless --path "$ROOT" --scene res://scenes/test_battle.tscn > "$log" 2>&1
	local code=$?
	if [ $code -ne 0 ] || ! grep -q "BATTLE INPUT" "$log"; then
		fail "UI-тесты боя: код $code"
		grep -nE "ERROR|SCRIPT ERROR|at: push_error" "$log" | head -40
		return 1
	fi
	grep -E "BATTLE INPUT" "$log"
}

check_media() {
	local log="$LOG_DIR/media.log"
	log "Звук/профиль/экраны: scenes/test_meta.tscn ..."
	"$BIN" --headless --path "$ROOT" --scene res://scenes/test_meta.tscn > "$log" 2>&1
	local code=$?
	if [ $code -ne 0 ] || ! grep -q "META TESTS PASSED" "$log"; then
		fail "звук/профиль: код $code"
		grep -nE "ERROR|SCRIPT ERROR|META TESTS" "$log" | head -40
		return 1
	fi
	grep -E "META TESTS" "$log"
}

[ -d "$ROOT/.git" ] || { fail "запускать из репозитория проекта"; exit 1; }
mkdir -p "$LOG_DIR"
resolve_engine || exit 2
log "движок: $("$BIN" --version 2>/dev/null)"

status=0
case "$MODE" in
	import) check_import || status=1 ;;
	logic)  check_logic  || status=1 ;;
	ui)     check_ui     || status=1 ;;
	fx)     check_fx     || status=1 ;;
	media)  check_media  || status=1 ;;
	all)    check_import || status=1; check_logic || status=1; check_ui || status=1; check_fx || status=1; check_media || status=1 ;;
	*) fail "неизвестный режим: $MODE (import|logic|ui|fx|media|all)"; exit 1 ;;
esac

if [ $status -eq 0 ]; then
	printf '\033[32m[OK]\033[0m все проверки пройдены. Логи: %s\n' "$LOG_DIR"
else
	printf '\033[31m[FAIL]\033[0m есть проблемы, см. %s\n' "$LOG_DIR"
fi
exit $status
