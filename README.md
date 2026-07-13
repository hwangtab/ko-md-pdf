# ko-md-pdf

한글 마크다운 문서를 **디자인 잘된 PDF**로 변환하는 [Claude Code](https://claude.com/claude-code) 스킬.

`pandoc(GFM) → HTML → Chrome headless → PDF` 파이프라인으로, 한글 마크다운에서 흔히 깨지는 지점(폰트, 표 정렬, 페이지 분리, 볼드 경계)을 모두 처리한 검증된 방식입니다.

## 특징

- **한글 폰트 깨짐 없음** — Pretendard·Noto Serif KR 웹폰트 임베드
- **표·페이지 분리 최적화** — 표 헤더 매 페이지 반복, 행 단위 보호, 헤딩-표 묶음, 빈 페이지 방지
- **두 가지 디자인 프리셋**
  - `business` (기본) — 그로테스크·검정 헤더·스틸 네이비 액센트. 제안서·보고서·사업계획서
  - `magazine` — 세리프·다크그린·골드 액센트·표 강조. 기획안·매거진·포트폴리오
- **표지 자동 생성** — 첫 H1 + 메타 인용구를 표지 페이지로

## 요구 사항

- macOS (Chrome/Chromium 설치)
- [pandoc](https://pandoc.org/) — `brew install pandoc`

## 설치

Claude Code 스킬로 사용하려면 이 저장소를 스킬 디렉토리에 두면 됩니다.

```bash
git clone https://github.com/hwangtab/ko-md-pdf.git ~/.claude/skills/ko-md-pdf
```

## 사용법

```bash
# 기본 (business 톤)
bash ~/.claude/skills/ko-md-pdf/scripts/build.sh 문서.md 문서.pdf

# 잡지 톤
bash ~/.claude/skills/ko-md-pdf/scripts/build.sh 문서.md 문서.pdf --preset magazine

# 빌드 후 자동으로 열기
bash ~/.claude/skills/ko-md-pdf/scripts/build.sh 문서.md 문서.pdf --open

# 커스텀 CSS
bash ~/.claude/skills/ko-md-pdf/scripts/build.sh 문서.md 문서.pdf --style my-style.css
```

### 옵션

| 옵션 | 설명 |
|---|---|
| `--preset <name>` | 디자인 프리셋: `business`(기본) \| `magazine` |
| `--style <css>` | CSS 파일 직접 지정 (`--preset`보다 우선) |
| `--title <text>` | 문서 제목 (기본: 마크다운 H1) |
| `--open` | 빌드 후 PDF 열기 |

## 디자인 커스터마이징

프리셋 CSS(`templates/style-business.css`, `templates/style-magazine.css`)의 `:root` 변수로 색을 조정하거나, 사본을 만들어 `--style`로 지정합니다.

- `--ink` 본문 색 · `--paper` 배경 · `--accent` 헤더 강조 · `--highlight` 포인트
- **표지 라벨**(business): `h1:first-of-type::before`의 content(`'PROPOSAL'`)를 문서 유형에 맞게 변경

## 구조

```
ko-md-pdf/
├── SKILL.md                     # 스킬 정의 + 한글 마크다운 함정 13선
├── scripts/build.sh             # 빌드 스크립트
├── templates/
│   ├── style.css                # 기본 프리셋(business) 사본
│   ├── style-business.css       # business 프리셋
│   └── style-magazine.css       # magazine 프리셋
└── references/troubleshooting.md
```

## 라이선스

MIT
