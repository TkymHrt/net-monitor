# Net Monitor の開発

Windows 11 x64 用のローカル監視アプリ。現在は開発基盤とイベント履歴の空画面まで。着手前に README.md の設計判断と対象範囲を読む。

- 初回は `mise trust`、`mise install`、`mise run setup`。共通の入口は `mise tasks`。提出前は `mise run check` と `mise run build` を実行し、未検証の項目を報告する。
- Rust の起動・接続処理は src/、表示は ui/、開発用の自動化は scripts/ に置く。Windows API 呼び出しや永続化を UI コールバックから直接行わない。
- 検知ルールには入力イベント、判定の根拠、境界条件のテストを添える。テストにはローカルで生成した架空のイベントを使う。利用者の実行パスや通信先を外部へ送信しない。
- UI は標準ウィジェットと ui/theme.slint のトークンを優先する。ローカル UI 確認は mise run preview と README の PowerShell 手順を使う。保存後の状態を MCP の画像で確認し、要素 ID や配置の変更後はビューアを再起動する。
- CI と Rust 連携は mise run ui-test の headless 実アプリで検証する。製品の Cargo features に追加しない。常設の Codex MCP 登録は不要。
- .agents/skills の rust-best-practices、rust-review、slint、ui-ux-pro-max、gh-actions-lock を該当作業で参照する。詳細資料は必要な箇所だけ読む。
- 依存更新はマニフェスト・ロック・ツールのハッシュを一緒に確認する。CI の actions を変えたら `gh actions-lock` と `gh actions-lock --verify` を実行する。
