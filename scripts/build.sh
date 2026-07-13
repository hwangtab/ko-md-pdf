#!/usr/bin/env bash
# ko-md-pdf: 한글 마크다운을 디자인 잘된 PDF로 변환
# Usage: build.sh <input.md> <output.pdf> [--open] [--preset <name>] [--style <css>] [--title <text>]

set -euo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEFAULT_STYLE="$SKILL_DIR/templates/style.css"   # = business 프리셋 (기본)

# ----- 인자 파싱 -----
INPUT=""
OUTPUT=""
OPEN_PDF=false
STYLE_PATH="$DEFAULT_STYLE"
STYLE_EXPLICIT=false
TITLE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --open) OPEN_PDF=true; shift ;;
    --preset)
      # 이름 프리셋 → templates/style-<name>.css 로 해석
      PRESET_PATH="$SKILL_DIR/templates/style-$2.css"
      if [[ ! -f "$PRESET_PATH" ]]; then
        echo "알 수 없는 프리셋: $2 (사용 가능: business, magazine)" >&2
        exit 1
      fi
      STYLE_PATH="$PRESET_PATH"; STYLE_EXPLICIT=true; shift 2 ;;
    --style) STYLE_PATH="$2"; STYLE_EXPLICIT=true; shift 2 ;;
    --title) TITLE="$2"; shift 2 ;;
    -h|--help)
      cat <<USAGE
ko-md-pdf 빌드 스크립트

사용법:
  build.sh <input.md> <output.pdf> [옵션]

옵션:
  --open               빌드 후 PDF 자동으로 열기
  --preset <name>      디자인 프리셋 선택: business(기본) | magazine
  --style <css>        CSS 파일 경로 직접 지정 (--preset보다 우선)
  --title <text>       문서 제목 (기본: 마크다운 H1 사용)
  -h, --help           이 도움말 표시

프리셋:
  business  그로테스크·검정 헤더·스틸 네이비 액센트 (제안서·보고서·사업계획서) — 기본값
  magazine  세리프·다크그린·골드 액센트·표 강조 (기획안·매거진·포트폴리오)

예시:
  build.sh docs/plan.md docs/plan.pdf                    # business(기본)
  build.sh docs/plan.md docs/plan.pdf --preset magazine  # 잡지 톤
  build.sh docs/plan.md docs/plan.pdf --style my.css     # 커스텀 CSS
USAGE
      exit 0
      ;;
    *)
      if [[ -z "$INPUT" ]]; then INPUT="$1"
      elif [[ -z "$OUTPUT" ]]; then OUTPUT="$1"
      else echo "알 수 없는 인자: $1" >&2; exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$INPUT" || -z "$OUTPUT" ]]; then
  echo "Usage: build.sh <input.md> <output.pdf> [--open]" >&2
  exit 1
fi

if [[ ! -f "$INPUT" ]]; then
  echo "입력 파일 없음: $INPUT" >&2
  exit 1
fi

if [[ ! -f "$STYLE_PATH" ]]; then
  echo "CSS 파일 없음: $STYLE_PATH" >&2
  exit 1
fi

# ----- 도구 확인 -----
if ! command -v pandoc >/dev/null 2>&1; then
  echo "pandoc이 설치되어 있지 않습니다. brew install pandoc" >&2
  exit 1
fi

CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
if [[ ! -x "$CHROME" ]]; then
  # 대체 경로 탐색
  for alt in \
    "/Applications/Chromium.app/Contents/MacOS/Chromium" \
    "/Applications/Google Chrome Canary.app/Contents/MacOS/Google Chrome Canary" \
    "$(command -v google-chrome 2>/dev/null || true)" \
    "$(command -v chromium 2>/dev/null || true)"
  do
    if [[ -n "$alt" && -x "$alt" ]]; then CHROME="$alt"; break; fi
  done
fi

if [[ ! -x "$CHROME" ]]; then
  echo "Chrome 또는 Chromium을 찾을 수 없습니다." >&2
  exit 1
fi

# ----- 작업 -----
WORKDIR=$(mktemp -d)
trap 'rm -rf "$WORKDIR"' EXIT

cp "$STYLE_PATH" "$WORKDIR/style.css"

# 출력 디렉토리 보장
OUTPUT_DIR=$(dirname "$OUTPUT")
mkdir -p "$OUTPUT_DIR"
OUTPUT_ABS=$(cd "$OUTPUT_DIR" && pwd)/$(basename "$OUTPUT")

# 마크다운 → HTML
PANDOC_ARGS=(
  -f gfm
  -t html5
  --standalone
  --metadata lang="ko"
  --css=style.css
  -o "$WORKDIR/doc.html"
)

if [[ -n "$TITLE" ]]; then
  PANDOC_ARGS+=(--metadata title="$TITLE")
fi

pandoc "$INPUT" "${PANDOC_ARGS[@]}"

# Chrome headless로 PDF
"$CHROME" \
  --headless=new \
  --disable-gpu \
  --no-pdf-header-footer \
  --virtual-time-budget=15000 \
  --print-to-pdf="$OUTPUT_ABS" \
  "file://$WORKDIR/doc.html" 2>/dev/null

if [[ ! -f "$OUTPUT_ABS" ]]; then
  echo "PDF 생성 실패" >&2
  exit 1
fi

# 결과 출력
SIZE=$(ls -lh "$OUTPUT_ABS" | awk '{print $5}')
PAGES=$(mdls -name kMDItemNumberOfPages "$OUTPUT_ABS" 2>/dev/null | awk '{print $3}')
echo "✓ PDF 생성 완료: $OUTPUT_ABS"
echo "  크기: $SIZE / 페이지: ${PAGES:-?}"

if $OPEN_PDF; then
  open "$OUTPUT_ABS"
fi
