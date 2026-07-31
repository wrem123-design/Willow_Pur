# Willow Free

Willow Free는 컴퓨터 MAC 주소나 기존 라이선스 파일 없이 설치해도 Willow 전체 명령을 사용할 수 있도록 정리한 무료 공개판입니다.

## 지원 환경

- Windows용 AutoCAD
- 검증 환경: AutoCAD 2026
- AutoCAD for Mac은 지원하지 않습니다. 기존 Willow 모듈이 Windows ActiveX와 컴파일된 VLX 구성요소를 사용합니다.

## 설치

1. 저장소를 ZIP으로 내려받아 원하는 폴더에 압축을 풉니다.
2. 실행 중인 AutoCAD를 모두 닫습니다.
3. `install-free.cmd`를 실행하고 Windows 관리자 권한 요청을 승인합니다.
4. 설치가 끝나면 AutoCAD를 다시 시작합니다.
5. 명령창에서 `WILLOW_FREE_STATUS`를 실행합니다.
6. `License check: disabled (free)`가 표시되면 무료판이 정상 로드된 상태입니다.

기본 설치 경로는 `C:\WILLOW`입니다.

## 설치 프로그램이 하는 일

- 공개판 실행에 필요한 파일만 `C:\WILLOW`에 설치합니다.
- 기존 MAC/라이선스 파일은 삭제하지 않고 `_legacy-license-backup` 폴더로 옮깁니다.
- 오류를 발생시키던 구형 시작 모듈은 `_legacy-module-backup` 폴더로 옮깁니다.
- AutoCAD 시작 항목을 `WILLOW_FREE.LSP` 하나로 정리합니다.
- AutoCAD 지원 파일 검색 경로와 신뢰할 수 있는 위치에 Willow 폴더를 등록합니다.
- 신뢰할 수 있는 위치에 설치된 OpenDCL Runtime 폴더를 등록합니다.
- `WILLOW_FREE.LSP`가 OpenDCL과 필수 초기화 모듈을 순서대로 불러옵니다.
- 기존 AutoCAD 지원 경로와 시작 항목은 보존하고 Willow 경로만 추가·교체합니다.
- 변경 전 AutoCAD 프로필 값은 `%LOCALAPPDATA%\WillowFree\install-backups`에 JSON으로 백업합니다.
- 필요한 경우 공식 OpenDCL Runtime을 내려받아 해시와 전자서명을 확인한 뒤 설치합니다.

일반 사용자 계정에서 설치할 때에는 관리자 권한이 필요한 파일 설치만 별도 단계로 실행하고,
AutoCAD 사용자 설정은 설치를 시작한 실제 Windows 계정에 기록합니다.

설치 전 변경 내용을 확인하려면 PowerShell에서 다음 명령을 사용할 수 있습니다.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\install-free.ps1 -DryRun
```

## 무료판 구성

- `WIL_LICENSE_FREE.LSP`: 기존 모듈이 호출하는 라이선스 함수에 무료판 호환 응답을 제공합니다.
- `WILLOW_FREE.LSP`: 라이선스 호환 계층, 핵심 모듈, 메뉴를 안전한 순서로 로드합니다.
- `WIL_SHORTCUT_FREE.LSP`: AutoCAD 2026에서 오류가 나던 구형 단축키 편집기를 소스 기반 편집기로 대체합니다.
- `WIL_SHORTCUT_FREE.DCL`: 단축키 검색·편집 화면입니다.
- `WIL_SHORTCUT_MODULES.DAT`: 단축키 대상 명령 108개와 실제 모듈의 연결표입니다.
- `MENU/willow.mnl`: 새 도면을 열 때도 무료판 시작 파일을 다시 적용합니다.

`WIL_SHORTCUT` 명령으로 별칭 편집기를 열 수 있습니다. 기존 `MEMORY/WIL_SHORTCUT.DAT` 형식을 그대로 사용하며, 저장한 별칭은 다음 AutoCAD 실행에도 유지됩니다. 별칭으로 명령을 실행하면 필요한 VLX 모듈을 자동으로 불러옵니다.

## OpenDCL

일부 기존 Willow 모듈은 OpenDCL Runtime을 사용할 수 있습니다. 설치 프로그램은 AutoCAD 2026 호환 OpenDCL Runtime 9.3.3.1을 공식 SourceForge 배포본에서 받아 다음 값을 확인합니다.

- SHA-256: `FF58FA78E8473D0DF279ACA2471F9A7919BFEA721609240630A1A2632D8490CB`
- 전자서명 게시자: ManuSoft
- 라이선스: GPL-2.0-or-later

OpenDCL이 이미 설치되어 있으면 다시 설치하지 않습니다. 런타임 설치를 생략하려면 `install-free.ps1`에 `-SkipOpenDCL` 옵션을 사용할 수 있지만, OpenDCL을 요구하는 기존 모듈은 동작하지 않을 수 있습니다.

## 공개판 개인정보 보호

다음 파일은 공개 저장소와 설치 대상에서 제외합니다.

- 컴퓨터별 `WIL_LICENSE` 및 `WIL_LICENSECHE.FAS`
- 로컬 빌드 경로가 들어갈 수 있는 Visual LISP `.prv`
- 최근 도면·출력 경로가 들어 있는 `MEMORY/*.SCR`
- 오류가 나던 구형 `WILLOW.VLX`, `WIL_SHORTCUT.VLX`

`MEMORY/*.DAT`는 사용자의 설정 데이터이므로 업그레이드 설치 시 기존 파일을 덮어쓰지 않습니다.

## 검증 결과

- AutoCAD 2026 Core Console에서 LSP 폴더의 VLX/FAS 모듈 113개 전체 로드 성공
- 라이선스 호환 응답 `FREE` 확인
- 단축키 대상 108개 전부 실제 모듈과 연결 확인
- 별칭 데이터 저장·재읽기 및 지연 로드 확인
- 실제 AutoCAD 2026 GUI에서 Willow 메뉴와 단축키 편집기 표시 확인
- 실제 AutoCAD 2026 GUI에서 무료 호환 계약으로 `WIL_CO-BORE`의 `Counter Bore` 설정 창 진입 확인
- 시작 및 편집기 시험 중 오류 대화상자 0개

실제 도면을 변경하는 각 명령의 결과는 도면 형식, 글꼴, 플로터, 회사별 템플릿 같은 외부 환경에 영향을 받을 수 있으므로 배포 전 대표 도면으로 한 번 더 확인하는 것을 권장합니다.

## 라이선스

이 저장소의 Willow Free 코드는 MIT License로 배포됩니다. 자세한 조건은 저장소 루트의 `LICENSE`를 확인하세요. OpenDCL 등 제3자 구성요소에는 각 구성요소의 별도 라이선스가 적용되며 `THIRD_PARTY_NOTICES.md`에 정리되어 있습니다.
