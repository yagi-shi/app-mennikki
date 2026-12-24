# mennikki - ラーメン記録アプリ

## プロジェクト概要

ラーメンの食事履歴をシンプルに記録・管理できるiOSアプリ。明るく親しみやすいポップなデザインで、記録の追加・閲覧・検索・お気に入り管理が可能。

**プラットフォーム:** iOS 18.0+
**開発言語:** Swift
**UI:** SwiftUI（#27 で UIKit から移行した。Storyboard は起動画面だけで使う）
**データ永続化:** Core Data（ローカルのみ）

---

## 技術スタック

- **UI構築**: SwiftUI（アプリの入口も SwiftUI の `App`。Storyboard/XIB は起動画面だけで使う）
- **データ永続化**: Core Data
- **レイアウト**: SwiftUI のスタック（VStack、HStack など）
- **画像選択**: PhotosPicker（SwiftUI）
- **アーキテクチャ**: MVVM（ViewModel は Observation の `@Observable`）
- **デザインシステム**: カラフル、丸みのあるポップなUI

---

## 開発ルール・規約

### 1. UI実装の原則

#### Storyboard/XIB不使用
- **全てのUIをコードで構築する**
- アプリの入口は SwiftUI の `App`（`MennikkiApp`）。Main.storyboard と SceneDelegate は使わない
- 例外として、起動画面（`LaunchScreen.storyboard`）は、iOS の仕組み上 Storyboard で作る

#### SwiftUI の画面
- 画面は SwiftUI で作る
- 画面の View は、表示と画面の移動だけを受け持つ。記録の読み書きや、画面に出す値の組み立ては、ViewModel やモデルの型に置く
- 画面の移動の状態（今どの画面を開いているか）は、View の外の型（`RecordTabNavigation`。行きたいお店の店名を入れるシートは `ShopToVisitListViewModel`）に置き、テストする
- 余白や大きさの数値は、View の中の定数（例: `private enum Layout`）にまとめ、マジックナンバーを避ける

### 2. Core Data

- Core Dataスタックは `CoreDataManager`（シングルトン）が持ち、アプリの入口（`MennikkiApp`）で使い始める
- **NSPersistentContainer** を使用
- バックグラウンドコンテキストでのデータ操作を考慮
- 一覧の記録は、ViewModel が **NSFetchedResultsController** で取り出す（`RecordListViewModel`。行きたいお店の一覧も同じく `ShopToVisitListViewModel`）
  - NSFetchedResultsControllerDelegateで変更を検知し、controllerDidChangeContent(_:)で ViewModel の記録の配列を更新する
  - 一覧の画面（SwiftUI の `RecordGridView`）は、ViewModel の記録の配列を読んで描く。配列が変わると、自動で描き直される

### 3. デザインシステム

- **カラー、フォント、スタイルは定義済みのデザインシステムを使用**
- 詳細は `docs/10_design/04_デザインガイドライン.md` を参照
- `Color+App.swift`、`Font+App.swift`（Color、Font の extension）の定義を使う
- 色の値は、デザインガイドラインの表と同じにする（`Color+AppTests` で確かめる）
- アプリのアクセントカラー（アセットカタログの `AccentColor`）は、appPrimary と同じ色にする（`Color+AppTests` で確かめる）。画面全体（タブなど）に `.tint` を付けない（iOS 26 で、アラートや選択肢のボタンまで色が移るため）。iOS 26 のバーのボタンは、アクセントカラーでは色が付かないので、色を付けるボタンには、ボタンごとに `.tint` を付ける
- フォントは定義を使い、その場でサイズを書かない（`Font.system(size:)` を画面のコードで直接使わない）。新しい用途のフォントが必要なときは、先に定義を追加する
- フォントの定義は、iOS の標準の文字サイズの段階（テキストスタイル）から `Font.rounded(_:weight:)` で作り、独自のサイズは作らない。ナビゲーションバーとタブバーの文字は、標準の書体のまま使う（#27 で決めた）
- 例外として、SF Symbols のアイコンの大きさは、文字ではないのでフォントの定義を使わない。View の定数（例: `private enum Layout`）に書いた大きさで `.font(.system(size:weight:))` を使う。`.resizable()` で引き伸ばさない。アイコンの大きさは、移行前の UIKit の画面と同じく、「テキストサイズ」の設定では変えない（ただし、記録一覧の「検索を終了」の × は、移行前の UIKit の画面で検索欄の文字と一緒に大きくしていたので、`@ScaledMetric` で同じく大きくする）。今後、アイコンも文字と一緒に大きくする形に変え、この例外をなくす（README の TODO）
- 再利用可能なコンポーネントを作成（ボタン、カード、タグなど）

### 4. データ管理

#### Core Dataマイグレーション
- データモデル変更時のマイグレーション戦略を事前に検討

#### メモリ管理
- 写真データ（Data型）が大きくなる可能性があるため、適切なリサイズとキャッシュ管理を行う
- 画像は表示前に適切なサイズにリサイズ（最大長辺800px、JPEG品質0.75）
- サムネイルは CGImageSourceCreateThumbnailAtIndex でダウンサンプリング（最大300px）
- 画像キャッシュは NSCache（静的共有インスタンス）を使用

### 5. アクセシビリティ

- **全てのインタラクティブな要素に適切なaccessibilityLabelを設定**
- 操作方法が明確でない要素にはaccessibilityHintを設定
- 適切なaccessibilityTraitを設定（.button、.image、.headerなど）
- Dynamic Type対応を考慮

### 6. 読みやすいコード（リーダブルコード）

- 書籍『リーダブルコード』（ダスティン・ボズウェル、トレバー・フーシェ 著、角征典 訳、オライリー・ジャパン）の内容に準拠して書く。内容は `readable-code` スキルにまとめてある
- コードを書く・直すときは、`readable-code` スキルに従う。PR を作る前に、変更したコードをスキルの「見直しの観点」で確かめる
- 新しく書くコードと、変更するコードに当てはめる。関係のないコードを、このためだけに書き換えない（必要なら issue を分ける）
- スキルと CLAUDE.md の規約がぶつかるときは、CLAUDE.md を優先する

---

## プロジェクト構成

```
mennikki/
├── Models/              # Core Dataモデル、Enum定義（RamenType, Prefecture, RootScreen）、詳細画面のヘッダーの高さ（RecordDetailHeader）、保存する写真の縮小と変換（RecordPhotoEncoder）、一覧のカードに出す値（RecordCardContent）とサムネイル（RecordThumbnail）
├── MennikkiApp.swift    # アプリの入口（SwiftUI の App）。データを開けたかで、タブの画面か知らせる画面を出す。開けなかったときは、保護が解けたときと前に出たときに開き直す
├── Views/               # SwiftUI の画面（RecordTabsView, StoreLoadErrorView, RecordListView, FavoriteListView, ShopToVisitListView, ShopNameSheet, RecordDetailView, AddRecordView）と部品（RecordGridView, RecordCardView, EmptyStateView, RecordListEmptyStateView, StarRatingInputView, PushDownButtonStyle）
├── ViewModels/          # 画面ごとのViewModel（RecordListViewModel, ShopToVisitListViewModel, RecordDetailViewModel, AddRecordViewModel）と、タブの中の画面の移動の状態（RecordTabNavigation）、アプリの入口で出す画面（RootScreenViewModel）、一覧の変更の知らせを受ける型（FetchedResultsChangeReceiver）
├── Managers/            # CoreDataManager（シングルトン）
├── Extensions/          # Color, Font, UIImage 拡張
├── Assets.xcassets      # 画像と色（アプリのアクセントカラーの AccentColor を含む）
└── mennikki.xcdatamodeld # Core Data のモデルファイル（版ごとに分ける。今の版は版 2。前の版は消さない）
```

---

## 設計書の参照

詳細な設計情報は以下のドキュメントを参照してください：

- **[機能仕様書](docs/10_design/01_機能仕様書.md)** - 各機能の詳細仕様
- **[画面設計書](docs/10_design/02_画面設計.md)** - 画面構成、ナビゲーション構造
- **[データモデル設計書](docs/10_design/03_データモデル設計.md)** - Core Dataエンティティ、フィールド定義
- **[デザインガイドライン](docs/10_design/04_デザインガイドライン.md)** - カラー、フォント、UI要素のスタイル
- **[テストケース](docs/30_test/test.md)** - 手動テストのケースと結果（第一回 2026/02/23、第二回 2026/10/29〜30・v1.1.0 のリリース前、第三回 2026/12/23〜25・v1.2.0 のリリース前）

---

## 実装ステータス

全チケット実装完了。

| チケット | 内容                           | 状態 |
| -------- | ------------------------------ | ---- |
| 001      | プロジェクト初期設定           | 完了 |
| 002      | デザインシステム構築           | 完了 |
| 003      | TabBarとNavigation構築         | 完了 |
| 004      | 記録一覧画面（CollectionView） | 完了 |
| 005      | 新規記録画面                   | 完了 |
| 006      | 記録詳細画面                   | 完了 |
| 007      | 記録編集機能                   | 完了 |
| 008      | 検索機能                       | 完了 |
| 009      | お気に入り機能                 | 完了 |
| 010      | アクセシビリティ対応           | 完了 |
| 011      | 最終調整とテスト               | 完了 |

### 既知の不具合

なし


---

## 開発環境・注意事項

- **Xcode** を使用。`PBXFileSystemSynchronizedRootGroup` によりファイルが自動追加されるため、pbxprojの手動編集は不要
- **Deployment Target は iOS 18.0**（2026-12-17 に 17.0 から上げた（#96）。タブの書き方（`TabView` の中の `Tab`）が iOS 18 からのため。iOS 18 は iOS 17 と同じ iPhone で動き、テストも iOS 18 と 26 で行っている。17.0 は、Swift 5.10 + Xcode 16.2 で `_swift_task_deinitOnExecutor` リンクエラーが発生したため、iOS 15 から変えたもの）
- UIKit は、写真の縮小・変換・サムネイルの処理（`UIImage`）と、データの保護が解けた知らせ（`UIApplication.protectedDataDidBecomeAvailableNotification`）だけで使う（写真は #27 で残すと決めた。知らせは #103 で決めた。SwiftUI と Foundation には、この知らせがないため）

## 開発フロー（必ずこの順で行う）
1. 作業前に対応するissueを確認する（なければ作る）
2. issueに受け入れ条件が「issueの書き方」の形式で書かれていることを確認する。
   無い・曖昧な場合は実装前に指示者へ確認する
3. 「自動テストで確認する」の条件ごとにテストを書き、失敗することを確認して
   `test: <内容> refs #<issue番号>` でコミットする
4. 実装してテストを通し、`feat: <内容> refs #<issue番号>` などでコミットする
   （接頭辞は「命名・紐付けのルール」から選ぶ）
5. 「手動で確認する」の条件と、自動テストで担保できない項目は、
   作業完了時に指示者へ明示的に伝える（確認済みとして扱わない）
6. 挙動の仕様が変わる場合は、同じPRで `docs/10_design/` の該当する設計書を更新する
7. PR本文は .github/pull_request_template.md に従い、
   受け入れ条件とテストの対応表、手動確認項目を埋める

## issueの書き方
- issue本文は .github/issue_template.md の書式に従う
- issueには、今回の変更分の仕様と受け入れ条件を書く
- アプリ全体の仕様の正は `docs/10_design/` の設計書とし、マージ時に変更分を反映する
- 受け入れ条件は「自動テストで確認する」「手動で確認する」の見出しに分けたチェックリストで書く
- 該当する条件がない見出しには「なし」と理由を書く

## 命名・紐付けのルール
- ブランチ名は `feature/<issue番号>-<英語の短い説明>`（例: `feature/12-add-rating`）
- コミットメッセージは `<接頭辞>: <内容> refs #<issue番号>` の形式にする
- 接頭辞は次のいずれかを使う
  - `test`: テストの追加・修正
  - `feat`: 機能の追加・変更
  - `fix`: 不具合の修正
  - `refactor`: 挙動を変えないコードの整理
  - `docs`: ドキュメントのみの変更
  - `chore`: ビルド設定やプロジェクト構成などの変更
- PR本文に `Closes #<issue番号>` を含める

## ブランチとリリースの流れ

### ブランチ
- リリースごとに、`main` から `dev_YYYYMM`（`YYYYMM` はリリースする月）を作る
- feature ブランチは `dev_YYYYMM` から切り、PR の向き先も `dev_YYYYMM` にする
- feature は 1 つずつマージする（スタックにしない）。次の feature ブランチは、マージ後の `dev_YYYYMM` から切る
- リリースする月が変わったら、指示者の指示で `dev_YYYYMM` の名前を実際の月に変える（GitHub のブランチ名の変更で行い、コミットは変えない）
- push は追跡先を設定せず、`git push origin <ブランチ名>` のようにリモートとブランチを明示する
- マージ済みのブランチは、手元と GitHub の両方から消す
- `main` は GitHub のルールセットで、削除と強制 push を禁止している
- `main` と `dev_` で始まるブランチは、GitHub のルールセット（require-pr-tests）で、Xcode Cloud のテスト（`mennikki | PR Tests`）が成功しないと PR をマージできない

### マージと issue
- マージは指示者が GitHub で行う
- `Closes #<issue番号>` で issue が自動で閉じるのは `main` 向けの PR だけ。`dev_YYYYMM` 向けの PR がマージされたら、issue を手で閉じる
- README の TODO に対応する項目がある issue では、その PR の中で TODO の `[ ]` を `[X]` にする

### リリースの手順
1. `dev_YYYYMM` で、バージョン番号とビルド番号を上げる
2. 直前のリリースのタグと比べて、データ層（`mennikki.xcdatamodeld`、`Managers/`、`Models/`）の差分を確かめる
   （例: `git diff v1.1.0-6 HEAD -- mennikki`）
3. `.github/workflows/` のアクションに新しい版が出ていないか、配布元のリリースの一覧で確かめる
   （例: `gh release list -R actions/checkout`）。出ていれば、feature ブランチでコミットの SHA と版のコメントを更新し、
   `dev_YYYYMM` にマージする。アクションは、タグではなくコミットの SHA で指定する。
   メジャー版が上がったとき（例: v6 → v7）は、変更点を確かめてから、上げるかを指示者と決める
4. 指示者が App Store Connect（Users and Access →「Xcode Cloud」のタブ）で、Xcode Cloud の今月の使用量を確かめる。
   月 25 時間に近ければ、使い方を指示者と相談する
5. 指示者がビルドを App Store Connect にアップロードし、リリース前の手動テスト（`docs/30_test/test.md`）を行う
6. テストの結果を `docs/30_test/test.md` に記録する。記録は、そのリリース用ブランチで、`main` へマージする前に行う
   （ドキュメントだけの変更なので、タグを付けたあとや審査中に入れてよい）
7. 審査に出すビルドが決まったら、そのビルドを作ったコミットにタグ `v<バージョン>-<ビルド番号>`（例: `v1.1.0-6`）を付け、
   `git push origin <タグ名>` で送る。GitHub Release は作らない
8. `dev_YYYYMM` → `main` の PR を作る。マージは審査に通ってから、「Create a merge commit」で行う
   （Squash にすると、タグの指すコミットが `main` の履歴から外れる）
9. リジェクトで再提出するときは、`dev_YYYYMM` で直してビルド番号を上げ、再提出したコミットに新しいタグを付ける
10. マージしたら、手元の `main` を最新にし、`dev_YYYYMM` を手元と GitHub から消す

## テストのルール
- Model / ViewModel / ロジック層は、受け入れ条件に対応するテストを先に書いてから実装する
- テストは Swift Testing（`import Testing`）で書く
- テストは `mennikkiTests` ターゲットに、`<対象クラス名>Tests.swift` の名前で作る
- SwiftUI の View にロジックを追加しない。UIKit と SwiftUI に依存しない ViewModel（`ViewModels/`）やクラスに切り出してテストする
- ViewModel は `CoreDataManager` を外から受け取り、自分では作らない。本番の保存ファイルを 2 か所から開かないため。画面から作るときは引数を省いて `shared` を使い、テストでは `CoreDataManager(inMemory: true)` を渡す
- UIのみの変更は自動テスト不要（代わりに手動確認項目を挙げる）
- テストでは `CoreDataManager(inMemory: true)` でインメモリのストアを作って使い、`CoreDataManager.shared` には書き込まない
- テストは次のコマンドで実行する（シミュレータは手元にあるものを指定する）

```sh
xcodebuild test -project mennikki.xcodeproj -scheme mennikki -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.5'
```

- PR を作ると、Xcode Cloud のワークフロー「PR Tests」が `mennikkiTests` を iPhone 17（iOS 26.5）のシミュレータで動かし、結果を PR に表示する。対象は、向き先が `dev_` で始まるブランチと `main` の PR。ワークフローの設定は Xcode と App Store Connect にあり、リポジトリには入っていない。設定の手順と中身は `docs/60_ci/01_Xcode Cloud の設定手順.md` にある
- PR は、Xcode Cloud のテストが成功してからマージする。失敗したら、原因を直してから push し直す
- Xcode の版は、手元と Xcode Cloud で同じにする（今は 26.6）。手元の Xcode を上げるときは、Xcode Cloud のワークフローの版と、上のテストのコマンドのシミュレータの版もあわせて上げる
- Xcode Cloud を使える時間は、開発者登録に含まれる月 25 時間まで（使わなかった分は持ち越せない。残りが少なくなっても知らせる仕組みはない）。PR にコミットを足すたびにテストが動くので、コミットはまとめてから push する
- コミットのタイトルや本文に `[ci skip]` を入れない。Xcode Cloud がビルドを飛ばし、テストの結果が届かないので、PR をマージできなくなる
- Xcode Cloud が止まっているときや、月 25 時間を使い切ったときに限り、指示者が例外（bypass）で PR をマージしてよい。その前に、手元で上のテストのコマンドを動かして成功を確かめ、結果を PR に書く
- 有料のプランの申し込みなど、費用がかかることは、指示者と相談して決める。有料のプランは、Account Holder が Apple Developer アプリで申し込んだときだけ始まる（使い切っても、自動で有料にはならない）

## 実機での手動確認が必要なもの
以下に該当する変更は、自動テストだけで完了扱いにしない
- レイアウト・見た目（画面サイズ差、ダークモード、Dynamic Type）
- アニメーション、ジェスチャー、スクロールの操作感
- カメラ、写真、位置情報、通知などの権限・デバイス機能
- バックグラウンド復帰、アプリ再起動後のデータ保持
- パフォーマンス（体感速度、メモリ）

VoiceOver の読み上げは、実機での確認の対象外とする（読み上げのラベルは「5. アクセシビリティ」のとおりコードで設定する）

伝える際は「何を・どの手順で・何が期待結果か」を箇条書きで示す

## 指示者への質問
- 指示者への質問は番号付きで、選択肢があれば明示し、推奨があれば示す
- 欠点や「できない」ことを伝える前に、避ける方法（別の API、引数、設定など）がないかを調べる。既定の動きだけで決めない。指示者が誤った前提で選ばないようにするため。選択肢から外すとき、推奨を決めるとき、指示者の質問に答えるときも同じ
- 調べる先は配布元の資料とする（Apple なら開発者向けの資料。その API のページだけでなく、関連する API も見る）。見つかった方法は、アプリが対応する最も古い iOS で使えるかも確かめて書く
- 欠点や「できない」ことを伝えるときは、それぞれに、避ける方法を「調べた（調べた資料と、試したこと）」か「まだ調べていない」かを書く
- 前に伝えた欠点や「できない」ことが誤りと分かったら、すぐに伝え直す