# 한글 마크다운 → PDF 변환 트러블슈팅 사례

이 문서는 실제 프로젝트(sickbaby 첫 정규 기획안 PDF 변환)에서 마주친 모든 함정과 해결 과정을 담음. 새 프로젝트에서 같은 문제가 반복되면 이 문서를 참고.

---

## 함정 1: 표지가 두 번 출력됨

**증상**: 1페이지·2페이지에 같은 H1 제목이 두 번 보임. 첫 번째는 메타에서 들어간 짧은 제목, 두 번째는 마크다운의 풀 H1.

**원인**: pandoc `--standalone --metadata title="..."` 옵션이 자동으로 `<header id="title-block-header">` 블록을 만들어 H1을 또 출력. 마크다운 본문에 이미 H1이 있으면 중복.

**해결**:
```css
header#title-block-header { display: none; }
```

---

## 함정 2: §1, §2 같은 섹션 제목이 페이지 밑바닥에서 시작

**증상**: H2 ("1. 컨셉 & 사운드 디렉션")가 이전 페이지의 마지막 줄로 가고 본문은 다음 페이지로 끊김.

**원인**: 한국 마크다운 관행상 H1은 표지 1개뿐, 모든 섹션이 H2. H2에 페이지 분리 규칙 없으면 자연 흐름 따라 어디든 위치.

**해결**: H2를 무조건 새 페이지에서 시작.
```css
h2 { 
  break-before: page; 
  page-break-before: always; 
}
```

---

## 함정 3: 본문 첫 단락이 H3 위로 끌려 올라감

**증상**: §1.1 H3 ("1.1 메인 컨셉") 앞에 본문이 인접해서 표시되어 마치 한 줄로 합쳐진 것처럼 보임.

**원인**: 표지 디자인용으로 만든 부정적 마진 (`body > p:first-of-type { margin-top: -65mm }`)이 표지가 아닌 §1.1 첫 단락에 적용됨. `:first-of-type`은 첫 번째 p 태그를 찾는데, body 직속 첫 p가 §1.1의 본문일 수 있음.

**해결**: 부정적 마진 사용 금지. 표지는 첫 H1의 `::before`/`::after` pseudo-element + 충분한 상단 마진으로만 처리.

---

## 함정 4: 표지 메타 정보가 다음 페이지로 잘려 넘어감

**증상**: 표지 H1만 1페이지, "작성: 황경하 / 버전: ..." 등 메타 인용구는 2페이지 시작.

**원인**: 표지 H1 영역이 너무 커서 인용구가 같은 페이지에 안 들어감.

**해결**:
1. H1 영역 줄임 (마진/크기)
2. H1에 `break-after: avoid` (인용구와 묶음)
3. 첫 blockquote는 표지 메타 톤으로 (베이지 박스 X, 가는 윗선만)

```css
h1:first-of-type { 
  break-after: avoid; 
  margin: 60mm 0 12mm 0; 
}

body > blockquote:first-of-type {
  background: transparent;
  border: none;
  border-top: 1px solid var(--rule);
  padding: 5mm 0 0 0;
  font-size: 9.5pt;
  font-style: normal;
  color: var(--ink-muted);
}
```

---

## 함정 5: 빈 페이지 발생 (페이지 break 중복)

**증상**: 14페이지 같은 중간 페이지가 통째로 비어 있음. 또는 표지 다음 2페이지가 빈 채로 H2가 3페이지에서 시작.

**원인 a)** blockquote에 `break-after: page` + 다음 hr + 다음 H2 `break-before: page` → 두 번 break 발동 → 중간 빈 페이지

**원인 b)** hr이 페이지 끝에 가지 못해 다음 페이지 시작에 위치, 그 다음 H2도 또 새 페이지 강제 → hr만 있는 빈 페이지

**해결**:
1. 단일 break 트리거 사용 (H2 `break-before: page` 만 두고 다른 곳에 break-after page 안 줌)
2. hr 모두 숨김:
   ```css
   hr { display: none; }
   ```
   (H2가 새 페이지에서 시작하므로 hr 디바이더 불필요)
3. 또는 표지 직후 첫 hr만:
   ```css
   body > hr:first-of-type { display: none; }
   ```

---

## 함정 6: 표가 페이지 중간에서 강제로 잘림

**증상**: 표가 페이지 끝에서 일부 행만 잘려 나가거나, 표 통째로 다음 페이지로 가서 큰 빈 공간 발생.

**원인**: `table { break-inside: avoid }` 줬는데 표가 페이지 한 장보다 큼. 강제로 다음 페이지로 옮기지만 너무 커서 잘림.

**해결**: 표 자체는 자연 분리, 행 단위만 보호, 헤더 매 페이지 반복.
```css
table {
  break-inside: auto;
  page-break-inside: auto;
}
thead {
  display: table-header-group; /* 헤더 자동 반복 */
}
tbody tr {
  break-inside: avoid;
  page-break-inside: avoid;
}
```

---

## 함정 7: 헤딩 + 표가 분리됨

**증상**: H2/H3 헤딩은 페이지 끝, 그 직후 표는 다음 페이지로.

**해결**: 인접 셀렉터로 헤딩과 표 묶음.
```css
h2 + table, h3 + table, h4 + table {
  break-before: avoid;
  page-break-before: avoid;
}

h2, h3, h4 {
  break-after: avoid;
  page-break-after: avoid;
}
```

---

## 함정 8: 배경색 박스 안 텍스트가 가장자리에 붙음

**증상**: 표 헤더(검정)·표 셀·인용구(베이지)·코드블록 내부 텍스트가 박스 가장자리에 닿아 답답해 보임.

**해결**: 패딩 충분히.
```css
thead th { padding: 5mm 5mm; }
tbody td { padding: 4mm 5mm; }
blockquote { padding: 8mm 10mm 8mm 9mm; }
pre { padding: 7mm 9mm; }
code { padding: 1mm 2.5mm; }
```

---

## 함정 9: 좌우 여백 부족

**증상**: 본문이 페이지 좌우 가장자리에 닿아 답답해 보임.

**해결**: A4 기준 24/28mm가 적정.
```css
@page {
  size: A4;
  margin: 24mm 28mm 24mm 28mm;
}
```

---

## 함정 10: 한글 글자가 깨지거나 돋움/명조 폰트 미적용

**증상**: 한글이 시스템 기본 폰트로 나오거나, 일부 글자가 ▢ 모양으로 깨짐.

**원인**: Chrome headless가 기본 한글 폰트를 못 찾거나, 웹폰트 로드 시간 부족.

**해결**:
1. CSS 상단에 웹폰트 import (CDN):
   ```css
   @import url('https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/variable/pretendardvariable-dynamic-subset.min.css');
   @import url('https://fonts.googleapis.com/css2?family=Noto+Serif+KR:wght@400;500;600;700;900&display=swap');
   ```
2. Chrome 옵션에 `--virtual-time-budget=15000` (폰트 로드 시간 15초 확보)

---

## 함정 11: 한글 단어가 어색하게 끊김

**증상**: 줄 끝에서 한글 단어가 음절 단위로 끊겨서 가독성 떨어짐.

**해결**:
```css
body { 
  word-break: keep-all; 
  overflow-wrap: break-word; 
}
li, td, p { word-break: keep-all; }
```

---

## 함정 12: 리스트가 통째로 다음 페이지로 점프

**증상**: 긴 리스트가 페이지 끝 가까이 있을 때 통째로 다음 페이지로 옮겨가서 큰 빈 공간 발생.

**원인**: `ul, ol { break-inside: avoid }` 적용.

**해결**: 리스트 전체는 자연 분리, 항목 단위만 보호.
```css
ul, ol { 
  break-inside: auto; 
  page-break-inside: auto; 
}
li { 
  break-inside: avoid; 
  page-break-inside: avoid; 
}
```

---

## 함정 13: 고아·미망인 줄

**증상**: 단락의 첫 줄 또는 마지막 줄만 다음 페이지에 외로이 남음.

**해결**:
```css
p, li { 
  orphans: 3; 
  widows: 3; 
}
```

---

## 디버깅 워크플로우

PDF가 어색할 때 순서:

1. **첫 페이지 표지가 두 번 나오나?** → 함정 1
2. **§1, §2가 페이지 밑바닥에서 시작?** → 함정 2
3. **본문이 헤딩에 붙어 합쳐 보이나?** → 함정 3
4. **표지 메타가 다음 페이지로 갔나?** → 함정 4
5. **중간에 빈 페이지가 있나?** → 함정 5
6. **표가 어색하게 잘리나?** → 함정 6, 7
7. **배경색 박스 안 답답한가?** → 함정 8
8. **여백이 좁나?** → 함정 9
9. **한글이 깨졌나?** → 함정 10
10. **단어 끊김?** → 함정 11
11. **리스트가 통째 점프?** → 함정 12

각 함정의 CSS 패치를 적용하고 재빌드 → 확인 → 다음 함정으로.

---

## 알아두면 좋은 단축 명령

```bash
# 페이지 수 확인
mdls -name kMDItemNumberOfPages output.pdf

# PDF 텍스트 추출 (페이지 별 내용 확인)
pdftotext -f 1 -l 5 output.pdf -  # 1~5페이지
pdftotext -layout output.pdf -      # 전체

# 빠른 미리보기
open output.pdf
```
