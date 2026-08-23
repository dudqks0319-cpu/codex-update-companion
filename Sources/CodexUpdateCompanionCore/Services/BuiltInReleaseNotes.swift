import Foundation

enum BuiltInReleaseNotes {
    static let items: [ReleaseItem] = [
        chatGPTiOS160
    ]

    static func macAppReleaseNote(for version: String) -> ReleaseItem? {
        guard version.hasPrefix("26.616") else {
            return nil
        }
        return codexMac2616
    }

    static let codexMac2616 = ReleaseItem(
        id: "openai_changelog:codex-app-26-616-builtin",
        source: .openAIChangelog,
        version: "26.616",
        title: "Codex app 26.616",
        publishedAt: Date(timeIntervalSince1970: 1_781_740_800),
        url: AppConstants.codexChangelogURL,
        rawBody: """
        # Codex app 26.616

        ## 새 기능
        - Record & Replay 추가됨: macOS에서 시연한 작업 흐름을 재사용 가능한 skill로 만들 수 있음. 초기 제공 지역에는 EEA, 영국, 스위스가 제외되며 Computer Use가 켜져 있어야 함
        - 자동화 실행 기록 일괄 작업 추가됨: 자동화 실행 기록에서 모든 실행을 읽음 처리하거나 보관 가능한 실행을 한 번에 보관할 수 있음

        ## 개선 및 버그 수정
        - SSH 연결 관리 deep link 추가됨: SSH 연결 관리 화면으로 바로 이동할 수 있는 링크가 추가됨
        - Browser Use 탭 라우팅과 주석 유지 개선됨: 초안 브라우저 세션이 서버로 이동해도 보이는 탭 라우팅과 주석이 더 잘 유지됨
        - 성능 개선 및 버그 수정 추가됨: Mac 앱 전반의 성능과 안정성이 추가로 개선됨
        """,
        koreanSummary: """
        1. Mac 앱: 새 기능 - Record & Replay로 시연한 작업을 재사용 가능한 skill로 만들 수 있음
        2. Mac 앱: 새 기능 - 자동화 실행 기록을 일괄 읽음 처리하거나 보관할 수 있음
        3. Mac 앱: 개선 - SSH deep link, Browser Use 세션 유지, 성능과 안정성이 개선됨
        """,
        categories: [.codexApp, .newFeature, .bugFix],
        impactLevel: .medium
    )

    static let chatGPTiOS160 = ReleaseItem(
        id: "chatgpt_release_note:ios-1.2026.160",
        source: .chatGPTReleaseNote,
        version: "1.2026.160",
        title: "ChatGPT for iOS 1.2026.160",
        publishedAt: Date(timeIntervalSince1970: 1_781_827_200),
        url: URL(string: "https://help.openai.com/en/articles/6825453-chatgpt-release-notes")!,
        rawBody: """
        # ChatGPT for iOS 1.2026.160

        ## 새 기능
        - 워크스페이스 파일 브라우저 추가됨: 워크스페이스 안의 파일을 미리 확인하고, 프롬프트에 워크스페이스 경로를 바로 연결할 수 있게 됨
        - 디렉터리 선택기 추가됨: 새 스레드를 시작할 때 사용할 워크스페이스 폴더를 직접 선택하고, 모바일에서도 작업 시작 위치를 더 명확하게 잡을 수 있음
        - Diff 리뷰 전체 펼치기 / 접기 추가됨: 변경된 파일을 검토할 때 모든 Diff를 한 번에 펼치거나 접을 수 있어 코드 리뷰 흐름이 더 빠르고 보기 편해짐
        - MCP 승인 옵션 추가됨: MCP에서 요청한 작업을 승인할 때 현재 채팅에서만 허용하거나 여러 채팅에 걸쳐 허용하는 방식으로 더 세분화해 관리할 수 있음
        - LaTeX 렌더링 추가됨: Codex 메시지와 계획에서 LaTeX 수식이 보기 좋게 표시되어 수식, 계산식, 기술 문서 형태의 답변을 읽기 쉬워짐

        ## 개선 및 버그 수정
        - 실행 상태 표시 개선됨: 실행 중인 스레드, 대기 중인 프롬프트, 사이드 채팅, 서브에이전트 상태를 더 잘 구분할 수 있게 됨
        - 페어링 및 온보딩 개선됨: 오류 메시지가 더 명확해지고, 수동 페어링 코드 입력과 페어링 이후 호스트 선택 안정성이 개선됨
        - 작업 복구와 연결 안정성 개선됨: 작업 목록 복구, 재연결 상태 처리, 호스트별 새로고침, 스레드 성능이 더 안정적으로 동작함
        - Codex 프로필 및 설정 화면 개선됨: Codex 프로필 공유, 활동 기록 확인 흐름, 설정 화면 레이아웃이 정리됨
        - Goal 워크플로우 개선됨: 작성창에서 Goal을 더 쉽게 실행하는 바로가기, 데스크톱과 비슷한 Goal 메시지 동작, 재개된 질문 처리 방식이 개선됨
        - 메시지 및 대화 화면 개선됨: Assistant 메시지 동작, Transcript 레이아웃, 공개 Rate Limit 이름 표시가 더 명확해짐

        ## 수정된 문제
        - 스레드 목록에서 스와이프 액션이 멈추는 문제 수정됨
        - 새 스레드를 다시 열 때 메시지가 중복 표시되는 문제 수정됨
        - 생성된 서브에이전트가 최상위 작업 행처럼 보이는 문제 수정됨
        - 프롬프트 전송 시 연결 오류가 오해를 부르는 방식으로 표시되던 문제 수정됨
        """,
        koreanSummary: """
        1. 모바일 업데이트: 새 기능 - 워크스페이스 파일 확인, 디렉터리 선택, Diff 전체 펼치기/접기, MCP 승인 옵션, LaTeX 렌더링이 추가됨
        2. 모바일 업데이트: 개선 - 실행 상태, 페어링, 작업 복구, 프로필/설정, Goal, 메시지 화면이 더 명확해짐
        3. 모바일 업데이트: 버그 수정 - 스와이프 멈춤, 메시지 중복, 서브에이전트 표시, 연결 오류 문구 문제가 수정됨
        """,
        categories: [.mobileApp, .newFeature, .permission, .bugFix],
        impactLevel: .medium
    )
}
