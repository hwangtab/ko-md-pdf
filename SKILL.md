---
name: ko-md-pdf
description: 한글 마크다운 문서를 디자인 잘된 PDF로 변환할 때 사용. pandoc GFM + Chrome headless 기반으로 마크다운 파싱 에러를 회피하고, 한글 웹폰트(Pretendard, Noto Serif KR)로 폰트 깨짐 없이 출력하며, 두 가지 디자인 프리셋(business 기본·magazine)과 페이지 분리 최적화까지 적용. 사용자가 'md to pdf', '마크다운을 PDF로', '한글 PDF 변환', '기획서 PDF', '문서 PDF 만들어줘', '디자인 PDF' 등을 언급하면 즉시 사용. 한글 본문 + 표 다수 + 인용구 포함된 제안서·보고서·기획서·매뉴얼 변환에 특화.
---

# 한글 마크다운 → PDF 변환 스킬

## 핵심 원칙

**pandoc(GFM) → HTML → Chrome headless → PDF** 파이프라인. 한글 처리·페이지 분리·디자인 모든 트러블슈팅을 거친 검증된 방식.

---

## Quick Start

### 1. 환경 확인 / 설치

```bash
# 도구 확인
which pandoc
ls "/Applications/Google Chrome.app" 2>/dev/null

# 설치 (없을 때만)
brew install pandoc
# Chrome은 mac에 거의 항상 설치되어 있음
```

### 2. 빌드 스크립트 실행

```bash
# 스킬 디렉토리의 build.sh 활용 (기본 = business 톤)
bash ~/.claude/skills/ko-md-pdf/scripts/build.sh \
  <input.md> \
  <output.pdf> \
  [--preset business|magazine]
```

또는 수동 (스킬 templates/style.css = business 프리셋 사용):

```bash
WORKDIR=$(mktemp -d)
cp ~/.claude/skills/ko-md-pdf/templates/style.css "$WORKDIR/style.css"

pandoc input.md -f gfm -t html5 --standalone \
  --metadata lang="ko" --css=style.css \
  -o "$WORKDIR/doc.html"

"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
  --headless=new --disable-gpu --no-pdf-header-footer \
  --virtual-time-budget=15000 \
  --print-to-pdf=output.pdf \
  "file://$WORKDIR/doc.html"
```

---

## 디자인 옵션

프리셋은 `--preset <name>`으로 선택. **기본값은 business.**

| 프리셋 | 파일 | 톤 | 추천 용도 |
|----|----|----|----|
| **business** (기본) | `templates/style-business.css` | 그로테스크, 검정 헤더, 무채색+스틸 네이비 액센트 | 제안서, 보고서, 사업계획서 |
| **magazine** | `templates/style-magazine.css` | 세리프, 무채색+다크그린+골드 액센트, 표 강조, 잡지 헤더 | 기획안, 매거진 콘텐츠, 포트폴리오 |

- `templates/style.css`는 기본 프리셋(business)의 사본이며 `--preset`/`--style` 미지정 시 사용된다.
- **표지 라벨**: business 프리셋은 `h1:first-of-type::before`의 content가 `'PROPOSAL'`. 문서 유형(REPORT, PLAN 등)에 맞게 그 값만 바꾸면 된다.
- 완전히 다른 톤이 필요하면 프리셋 CSS를 사본 만들어 수정 후 `--style <css>`로 지정.

---

## 한글 마크다운 파싱 에러 회피 — 학습된 함정 13개

### (1) 한글 폰트 깨짐 → 웹폰트 임베드

해결: CSS 상단에 Pretendard + Noto Serif KR CDN import. `@import url('https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/variable/pretendardvariable-dynamic-subset.min.css');`

### (2) 표 정렬 깨짐 → pandoc GFM 모드

`-f gfm` 명시. `-f markdown_strict`나 기본 markdown은 한글 + 표에서 정렬 깨질 수 있음.

### (3) 한글 단어 줄바꿈 어색함 → keep-all

```css
body { word-break: keep-all; overflow-wrap: break-word; }
li, td, p { word-break: keep-all; }
```

### (4) pandoc `--standalone --metadata title=` 옵션 → 표지 중복 출력

`--standalone` + `--metadata title="..."`을 같이 쓰면 pandoc이 자동으로 `<header id="title-block-header">`를 생성. 마크다운에 H1이 이미 있으면 표지가 두 번 출력됨.

해결: CSS에서 숨김.
```css
header#title-block-header { display: none; }
```

### (5) H1이 페이지 밑바닥에서 시작

원인: 한국 마크다운은 보통 H1이 표지 1개뿐이고, 섹션이 H2로 시작. H2에 페이지 break 규칙 없으면 페이지 흐름 따라 어디든 들어감.

해결: H2를 새 페이지에서 시작.
```css
h2 { break-before: page; page-break-before: always; }
```

### (6) 표가 페이지 중간에 강제로 잘림

원인: `table { break-inside: avoid }` 줬는데 표가 페이지보다 크면 강제 분리.

해결: 표 자체는 자연 분리, 행 단위만 보호, 헤더 매 페이지 반복.
```css
table { break-inside: auto; }
tbody tr { break-inside: avoid; }
thead { display: table-header-group; }
```

### (7) 헤딩 직후 콘텐츠가 다음 페이지로 끊김

해결: 헤딩에 break-after: avoid + 표 직전 헤딩 묶음.
```css
h2, h3, h4 { break-after: avoid; page-break-after: avoid; }
h2 + table, h3 + table, h4 + table { break-before: avoid; }
```

### (8) 인용구·코드블록의 배경색 박스 안 텍스트가 가장자리에 붙음

해결: 충분한 패딩.
```css
blockquote { padding: 8mm 10mm 8mm 9mm; }
pre { padding: 7mm 9mm; }
thead th { padding: 5mm 5mm; }
tbody td { padding: 4mm 5mm; }
```

### (9) 좌우 여백 부족

A4 기준 24/28mm 가 적정. 더 좁으면 잡지 톤이 빠듯해 보임.
```css
@page { margin: 24mm 28mm 24mm 28mm; }
```

### (10) 표지 디자인 부정적 마진이 본문 첫 단락을 끌어올림

`body > p:first-of-type { margin-top: -65mm }` 같은 부정적 마진은 표지 다음 첫 단락에도 적용되어 본문 깨짐.

해결: 부정적 마진 사용 X. 표지는 첫 H1의 `::before`/`::after` pseudo + 충분한 상단 마진으로 처리.

### (11) 빈 페이지 발생 (페이지 break 중복)

원인 1: blockquote에 `break-after: page` 줬는데 다음 hr이 있고, 그 다음 H2도 `break-before: always` → 두 번 break → 빈 페이지.

원인 2: hr이 페이지 시작에 위치 + 다음 H2가 또 새 페이지로 → hr만 있는 빈 페이지.

해결:
- 단일 break 트리거 사용 (H2 break-before만 쓰고 다른 곳에 break-after page 안 줌)
- hr 모두 숨김 `hr { display: none; }` (H2가 새 페이지에서 시작하므로 디바이더 불필요)
- 표지 직후 첫 hr만 숨겨도 됨: `body > hr:first-of-type { display: none; }`

### (12) 고아·미망인 줄

해결:
```css
p, li { orphans: 3; widows: 3; }
```

### (13) 리스트 전체가 통째로 다음 페이지로 점프

원인: `ul, ol { break-inside: avoid }` → 큰 리스트가 페이지 끝에서 통째로 다음 페이지로 가서 빈 공간.

해결: 리스트 전체는 자연 분리, 항목 단위 보호.
```css
ul, ol { break-inside: auto; }
li { break-inside: avoid; }
```

---

## 표지 페이지 구조 패턴

마크다운:
```markdown
# 문서 제목 v1.0

> 작성: 이름  
> 최종 수정: 날짜  
> 버전: v1.0 (요약)

## 0. Executive Summary
```

CSS 처리:
1. **첫 H1만 표지**: `h1:first-of-type` 큰 폰트 + 상단 마진 + ::before 라벨 + ::after 디바이더
2. **첫 blockquote는 메타 정보**: 베이지 박스 X, 위쪽 회색 가는 선 + 작은 회색 텍스트 (잡지 발행자 정보 톤)
3. **H1과 메타를 같은 페이지에**: H1에 `break-after: avoid`
4. **표지 직후 hr 숨김**: `body > hr:first-of-type { display: none }`
5. **다음 H2가 새 페이지에서 시작**: `h2 { break-before: page }`

---

## 빌드 스크립트 사용법

```bash
# 기본 사용 (business 톤)
bash ~/.claude/skills/ko-md-pdf/scripts/build.sh \
  docs/plan.md \
  docs/plan.pdf

# 잡지 톤으로
bash ~/.claude/skills/ko-md-pdf/scripts/build.sh \
  docs/plan.md \
  docs/plan.pdf \
  --preset magazine

# 빌드 후 자동 열기
bash ~/.claude/skills/ko-md-pdf/scripts/build.sh \
  docs/plan.md \
  docs/plan.pdf \
  --open
```

스크립트는 임시 디렉토리에 HTML 만들고 Chrome으로 PDF 출력 후 임시 정리.

---

## 디자인 톤 변경하고 싶을 때

프리셋으로 부족하면 프리셋 CSS를 복사해서 수정 후 `--style`로 지정:

```bash
mkdir -p build
cp ~/.claude/skills/ko-md-pdf/templates/style-business.css build/style.css
# build/style.css 수정 후
bash ~/.claude/skills/ko-md-pdf/scripts/build.sh input.md out.pdf --style build/style.css
```

**자주 바꾸는 변수** (CSS 상단 `:root`):
- `--ink`: 본문 텍스트 색
- `--paper`: 페이지 배경
- `--accent`: 헤더 강조 색 (business=스틸 네이비, magazine=다크그린)
- `--highlight`: 포인트 색

**표지 라벨** (business): `h1:first-of-type::before`의 content(`'PROPOSAL'`)를 문서 유형에 맞게 변경.

---

## 트러블슈팅 체크리스트 (PDF가 어색하게 나올 때)

다음 순서로 확인:

1. **표지가 두 번 나옴** → §함정(4): pandoc title block 숨김
2. **§1, §2가 페이지 밑바닥에서 시작** → §함정(5): H2 break-before 적용
3. **표가 페이지 중간에 잘림** → §함정(6): 표 자체 break-inside auto, 행 단위 avoid
4. **빈 페이지가 중간에 끼어 있음** → §함정(11): break 중복 제거, hr 숨김
5. **인용구/코드 안 텍스트가 가장자리에 붙음** → §함정(8): 패딩 늘림
6. **본문 첫 단락이 어색하게 위로 끌려감** → §함정(10): 부정적 마진 제거
7. **한글이 깨짐** → §함정(1): 웹폰트 import 확인 + Chrome --virtual-time-budget=15000으로 폰트 로드 시간 확보
8. **표 헤더가 다음 페이지에 안 반복됨** → `thead { display: table-header-group }` 누락
9. **헤딩 다음 본문이 다른 페이지로 분리됨** → §함정(7): break-after: avoid

---

## 참고 자료

- `templates/style-business.css`: business 프리셋 (기본)
- `templates/style-magazine.css`: magazine 프리셋
- `templates/style.css`: 기본 프리셋(business) 사본 — `--preset`/`--style` 미지정 시 사용
- `scripts/build.sh`: 빌드 스크립트 (`--preset business|magazine`)
- `references/troubleshooting.md`: 함정 상세 사례
