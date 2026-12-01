# Net Monitor

Windows 11 x64 向けのローカル監視アプリの開発基盤。初期画面では空のイベント履歴を表示し、「警告のみ表示」を切り替えられる。監視・履歴保存・トレイ常駐は今後の実装範囲。

## 初回セットアップ

PowerShell 7、mise（CI は 2026.11.2）、rustup、Visual Studio Build Tools の「C++ によるデスクトップ開発」（MSVC x64 と Windows SDK）を用意する。リポジトリのルートで実行する。

```powershell
mise trust
mise install
mise run setup
mise run dev
```

| コマンド | 用途 |
| --- | --- |
| `mise run fmt` / `fmt-check` | Rust、Slint、プロジェクトの TOML の整形・差分検査 |
| `mise run lint` | Clippy、UI コンパイル、製品の依存境界とツールチェーンの検査 |
| `mise run test` | Cargo の全ターゲットのテスト |
| `mise run preview` | ローカル UI 確認。公式ビューアで自動再読み込みと MCP を併用（ポート 9316） |
| `mise run screenshot` | 初期画面を target/preview.png に描画 |
| `mise run inspect` | 手動の CLI 検査用に headless アプリを起動。MCP の接続先は `http://127.0.0.1:9315/mcp`、終了は Ctrl+C |
| `mise run ui-test` | MCP で実際のアプリを起動し、初期表示・クリック・表示更新を確認 |
| `mise run audit` | cargo-deny で対象環境の RustSec アドバイザリと依存元を監査 |
| `mise run check` | 上記の品質検査をまとめて実行 |
| `mise run build` | target/release/net-monitor.exe を作成 |

初回はツール、crate、監査データの取得にネットワークを使用する。製品の画面はローカルだけで動作する。エージェントは必要なタスクをシェルから呼べる。ui-test は loopback の一時ポートを使い、検査後にアプリを終了する。MCP のツール一覧や画像データをモデルのコンテキストへ読み込む必要はない。

## ローカルで UI を操作する

`mise run preview` を起動し、別の PowerShell 7 で次を実行する。公式 Windows ビューアを使うため、.slint の編集・保存・操作確認を Rust の再ビルドなしで繰り返せる。

```powershell
. ./scripts/ui-mcp.ps1
$window = @{windowHandle=(Invoke-UiTool list_windows).windowHandles[0]}
$filter = Invoke-UiTool find_elements_by_id ($window + @{elementsId='MonitorWindow::warnings'})
Invoke-UiTool click_element @{elementHandle=$filter.elementHandles[0]} | Out-Null
Invoke-UiTool take_screenshot $window -ImagePath "$PWD/target/preview-click.png"
```

保存後の表示は MCP の `take_screenshot` で確認する。1.19.1 の実機検証では再読み込み後も要素ツリーに以前の文言が残った。要素 ID や配置を編集した場合、または最新の要素ツリーが必要な場合は Ctrl+C でビューアを終了し、再起動してハンドルを取得し直す。CI と Rust コールバックの結合確認には headless の実アプリを動かす `mise run ui-test` を使う。[公式ビューアの headless に関する議論](https://github.com/slint-ui/slint/pull/13111)

## 設計判断

- **ビルド**　Rust 2024、MSVC、Slint 1.19.1。Cargo の標準配置を使い、build.rs で Slint を事前コンパイルする。単一の実行ターゲットで開始し、src/main.rs がウィンドウの生成とイベントループを所有する。Cargo.lock と `--locked` で推移依存を固定。ツール更新時は rust-toolchain.toml と mise.toml を揃え、Slint の runtime・build・CLI と配布 ZIP の SHA-256 を一緒に更新する。[Cargo のプロジェクト構成](https://doc.rust-lang.org/cargo/guide/project-layout.html) · [Slint リリース](https://github.com/slint-ui/slint/releases/tag/v1.19.1)
- **表示**　ui/main.slint が画面を構成し、ui/theme.slint が配色と余白、ui/status-panel.slint が見出しと説明の組を受け持つ。入力部品には標準 CheckBox を使い、キーボード操作とアクセシビリティを活用する。初期構成は winit とソフトウェア描画。履歴グラフ実装時に実データで再描画コストを測定してレンダラーを再評価する。[Slint ガイド](https://docs.slint.dev/latest/docs/slint/)
- **監視機能の追加順序**　最初の収集機能を追加するときに Windows API を platform モジュールに閉じ込める。収集結果は値として純粋な判定関数に渡し、履歴と時刻を入力すれば同じ結果・理由になるよう設計する。保存、通知、UI への反映は判定後に分ける。常駐化では監視の寿命をウィンドウの表示状態から独立させ、トレイの終了操作で停止する。
- **依存の採用時期**　windows-rs は最初の OS 収集処理、tracing は診断イベントの導入時に選ぶ。Tokio は複数の非同期 I/O を調停する必要が生じた段階で評価する。現段階の Rust テストには cargo test で足りる。nextest、cargo-shear、ast-grep はテスト数・直接依存・モジュール規則が増えた段階で評価する。現在の製品と開発機能の境界は Cargo の解決した feature グラフを検査する。
- **CI**　Windows runner で setup、check、release ビルドを実行。Actions の解決結果は .github/workflows/actions.lock、Rust の依存解決結果は Cargo.lock が担う。監査データは新たな脆弱性を拾えるよう検査時に更新する。マージを必須チェックで制限する場合はリポジトリの ruleset で quality を指定する。[mise タスク](https://mise.jdx.dev/tasks/)
- **エージェント運用**　AGENTS.md には入口・境界・完了条件を置き、作業別の手順は既存の Skills から必要時に読む。設計判断と検証コマンドをリポジトリに残すことで、新規セッションでも同じ検証を再現できる。[AGENTS.md](https://developers.openai.com/codex/guides/agents-md/) · [Agent Skills](https://developers.openai.com/codex/skills/) · [Harness engineering](https://openai.com/index/harness-engineering/)

## 配布前の確認

監視開始前後の起動時間、アイドル CPU、ワーキングセット、履歴の書き込み量を対象機で計測する。Slint の配布ライセンス、必要な表示・同梱物は製品の配布形態が決まった段階で確認する。[Slint ライセンス](https://slint.dev/pricing)
