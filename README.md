# ☕ AWS Cafe 開店前トラブルを解決せよ！

サーバーレスの障害対応を、初心者がストーリー仕立てで体験するハンズオン教材です。

人気カフェ「AWS Cafe」の新しいモバイルオーダーアプリは、開発担当のパソコン（ローカル）では完璧に動いていた。ところがリリース当日、それをそのまま AWS に載せたら、開店1時間前に止まってしまった。参加者は呼ばれた AWS エンジニアとして、開店までにアプリを直します。

## 構成図

![AWS Cafe 構成図](docs/images/architecture.png)

元の図は [docs/images/architecture.drawio](docs/images/architecture.drawio) です。draw.io（diagrams.net）で開いて編集できます。

## チャレンジ

| # | 難易度 | 症状 | 学べること |
|---|---|---|---|
| 1 | ★☆☆ | メニューが表示されない！ | Lambda、CloudWatch Logs |
| 2 | ★★☆ | 予約の伝票が届いているはずなのに、画面に表示されない！ | DynamoDB、IAM ロール、最小権限 |
| 3 | ★★★ | お店の端末では動くのに、お客様のスマホから注文できない！ | API Gateway、GET と POST、CORS、デプロイ、開発者ツール |
| 4 | FINAL | 開店！最初のお客様の注文を通せ！ | API → 処理 → DB の全体像 |

## 進め方

運営が事前に環境を用意し、それを壊しておきます。参加者は壊れた環境に入って直す、という流れです。

このブランチ（`one-account-multi-env`）は、**1 つの AWS アカウントに複数チームの環境を同居させる**ためのものです。AWS からアカウントを払い出してもらえないとき、運営の既存のアカウントで開催できます。1 アカウント＝1 環境で開催するなら `main` ブランチを使ってください。

1. 運営が、既存のアカウントに CloudFormation でチームごとの正常なアプリをデプロイする
2. 運営が CloudShell でスクリプトを叩き、障害を仕込む
3. 運営がチームごとに参加者用の IAM ユーザーを作る。参加者が触れるのは、自分のチームのリソースだけ
4. 参加者が配られた IAM ユーザーでログインし、マネジメントコンソールで原因を調べて直す
5. 直したらお客様アプリの「クリア判定」で確認。4つ目をクリアすると「開店成功！🎉」が出る

## ドキュメント

参加者向け

- [00. ストーリーと構成](docs/00-story-and-architecture.md)
- [01. はじめに（ログインとアプリの準備）](docs/01-getting-started.md)
- [Challenge #1 メニューが表示されない！](docs/challenge-1.md)
- [Challenge #2 伝票が表示されない！](docs/challenge-2.md)
- [Challenge #3 お客様のスマホから注文できない！](docs/challenge-3.md)
- [Challenge #4 開店！最初のお客様の注文を通せ！](docs/challenge-4.md)
- [解答と解説](docs/answers.md)（イベント終了後に公開）

運営向け

- このページの [動かし方](#動かし方) 以降（事前準備・当日の進行・トラブル対応・片付け）

参考（今回は使わない）

- [スコアボード（得点・ランキング）の参考実装](extras/scoreboard/README.md)

## ファイル構成

```
cfn/aws-cafe.yaml            正常な AWS Cafe 環境（API Gateway + Lambda + DynamoDB）
cfn/team-user.yaml           参加者用 IAM ユーザー（既存のアカウントを使うとき用。自チームのリソースだけ触れる）
docs/images/                 構成図（architecture.drawio と、書き出した architecture.png）
lambda/broken/index.py       障害入りの Lambda コード（break スクリプトが使う）
scripts/deploy.sh            チームごとに環境をデプロイ
scripts/break-environment.sh 環境に障害を仕込む
scripts/verify.sh            各チームの状態（どこが壊れているか）を確認
scripts/fix-environment.sh   障害を直す（解答・リハーサル・救済用）
scripts/print-urls.sh        参加者に配るチーム専用アプリ URL を出力
scripts/create-team-users.sh 参加者用 IAM ユーザーをチームごとに作り、ログイン情報を出力
app/index.html               お客様アプリ（注文・伝票・クリア判定・ヒント・開店成功演出・ローカル版）
ops/countdown.html           「開店まであと○分」投影画面
extras/scoreboard/           （今回は未使用）得点・ランキングの参考実装。他企画用
```

## ローカル版を見る

AWS の環境がなくても、ブラウザで次の URL を開くだけで、お客様アプリを動かせます。何もインストールしなくて大丈夫です。

https://sho-taka4423.github.io/aws-cafe-serverless-handson/app/index.html?local=1

ストーリー上は「開発担当のパソコンで正常に動いていたお店」です。メニューの表示、注文、伝票の表示という、正常な状態を一通り触れます。データはブラウザに保存され、AWS には一切接続しません。

ローカル版は、お店の画面（メニュー・注文・伝票）だけを表示します。ミッションは出ません。伝票を最初の予約3枚に戻したいときは、伝票欄の「伝票を最初の状態に戻す」を押してください。

## 動かし方

既存の AWS アカウントに、チームごとの障害入り環境と参加者用の IAM ユーザーを作る手順です。作業は AWS の CloudShell とブラウザだけで済み、手元の PC に何かを入れる必要はありません。お客様アプリは GitHub Pages（https://sho-taka4423.github.io/aws-cafe-serverless-handson/app/index.html）で公開しているものを使います。

ここでは 6 チーム（環境ID `team01`〜`team06`）を例にします。「環境ID」は、運営がチームごとに割り当てる AWS 環境の名前です。AWS のリソース名とアプリの画面には、この環境IDが使われます。

- リージョンは東京（ap-northeast-1）を想定しています。
- スクリプトは CloudShell（bash / AWS CLI v2 / python3 / curl）で動くように書いていて、手元の Mac でも動作を確認しました。
- 実行するユーザーには、CloudFormation、IAM（名前付きロール・ユーザーの作成）、Lambda、API Gateway、DynamoDB、CloudWatch Logs の権限が要ります。
- 参加者にはルートユーザーや管理者を渡さず、3 で作る IAM ユーザーを配ってください。

### 1. CloudShell を開いてリポジトリを取得する

1. 管理者権限のあるユーザーで AWS マネジメントコンソールにログインし、画面右上のリージョンを「アジアパシフィック（東京） ap-northeast-1」にする
2. 画面上部（検索欄の右側）にある、ターミナルの形をした CloudShell アイコンを押して、CloudShell を開く
3. 次のコマンドを実行する

```bash
git clone -b one-account-multi-env https://github.com/Sho-taka4423/aws-cafe-serverless-handson.git
cd aws-cafe-serverless-handson
TEAMS=$(seq -f "team%02g" 1 6)   # team01 〜 team06
```

`TEAMS` は以降のコマンドで使います。CloudShell を開き直したときは、`cd` と `TEAMS=...` をもう一度実行してください。

Git が使えなければ、GitHub のリポジトリページでブランチを `one-account-multi-env` に切り替え、「Code」→「Download ZIP」で zip を手に入れてください。CloudShell の「アクション」→「ファイルのアップロード」で上げて展開します。展開したフォルダ名は `aws-cafe-serverless-handson-one-account-multi-env` になります。

### 2. チームごとの環境を作って障害を仕込む

```bash
./scripts/deploy.sh $TEAMS            # 正常な環境を作る（並列でデプロイ、数分）
./scripts/break-environment.sh $TEAMS # 3つの障害を仕込む
sleep 30
./scripts/verify.sh $TEAMS            # 全チームの状態を確認
```

全チームが次のように ❌ ×3 になれば準備完了です。`#3` が ✅ のままなら反映待ちなので、少し待ってから `verify.sh` をもう一度実行してください。

```
=== team01  https://xxxxxxxxxx.execute-api.ap-northeast-1.amazonaws.com/prod
  #1 GET /menu            : ❌ 障害あり (HTTP 502)
  #2 Scan 権限（伝票を読む）: ❌ 障害あり (ロールに dynamodb:Scan がない)
  #3 OPTIONS /orders (CORS): ❌ 障害あり (HTTP 403)
  DynamoDB 内の伝票の件数  : 3
```

仕込む障害の中身は次のとおりです。

| # | 内容 | 仕込み方 |
|---|---|---|
| 1 | Lambda コードで未定義変数 `MENU_ITEMS` を参照 → `/menu` が 502 | `lambda/broken/index.py` をアップロード |
| 2 | 予約伝票を 3 枚入れたうえで、IAM ロールのインラインポリシー `OrdersTableAccess` から `dynamodb:Scan`（読む権限）を削除 → `/orders` の GET が 502 | `put-item` で予約伝票を投入、`put-role-policy` で上書き |
| 3 | `/orders` の `OPTIONS` メソッドを削除し、`prod` ステージに再デプロイ | `delete-method` → `create-deployment` |

`break-environment.sh` は伝票（DynamoDB の項目）をいったん空にして、開店前の予約伝票を3枚（佐藤・鈴木・田中）入れ直します。リハーサルで直したあとも、もう一度実行すれば当日用の状態に戻せます。

### 3. 参加者用の IAM ユーザーを作る

チームごとに IAM ユーザー `aws-cafe-<環境ID>` を作ります。2 が終わってから実行してください（権限にそのチームの API の ID を使うため）。

```bash
./scripts/create-team-users.sh $TEAMS
```

1〜2分で、次のように表示されます。

```
ログインURL: https://123456789012.signin.aws.amazon.com/console
環境ID	ユーザー名	パスワード
team01	aws-cafe-team01	xxxxxxxxxxxxxxxx
team02	aws-cafe-team02	xxxxxxxxxxxxxxxx
...
```

- **パスワードが表示されるのは、このときだけです。** すぐに控えてください。
- 控え損ねたチームがあれば、`./scripts/create-team-users.sh team03` のようにそのチームだけ実行し直すと、パスワードが作り直されます。前のパスワードは使えなくなります。
- 初回ログイン時に、パスワードの変更は求められません。

ユーザーごとの権限は [cfn/team-user.yaml](cfn/team-user.yaml) にあります。ハンズオンで使う操作だけを、自分のチームのリソースに絞って許可しています。

| サービス | できること | 対象 |
|---|---|---|
| Lambda | コードと設定を見る・直す・Deploy、環境変数の追加、テスト実行 | `aws-cafe-<環境ID>-order-function` |
| CloudWatch Logs | ログを読む | `/aws/lambda/aws-cafe-<環境ID>-order-function` |
| DynamoDB | テーブルを見る、伝票を読む・足す | `aws-cafe-<環境ID>-orders` |
| IAM | ロールとインラインポリシーを見る・直す | `aws-cafe-<環境ID>-order-function-role` |
| API Gateway | API の中身（メソッド・CORS・デプロイ）を見る・直す。API そのものの削除はできない | そのチームの API |
| 共通 | 東京リージョンでの一覧表示、メトリクスの閲覧 | すべて（名前の一覧だけ） |

知っておいてほしいこと:

- **一覧画面では、アカウント内のほかのリソースの名前も見えます。** Lambda の関数一覧や DynamoDB のテーブル一覧などは、AWS の仕様でリソースを絞れないためです。中身を開いたり変えたりはできません。名前を見られて困るものが東京リージョンにあるなら、このアカウントは避けてください。
- **#2 で IAM ポリシーを編集できても、ほかのリソースには届きません。** Lambda ロールに Permissions Boundary（[cfn/aws-cafe.yaml](cfn/aws-cafe.yaml) の `OrderFunctionBoundary`）を付けてあるので、インラインポリシーに何を書いても、効くのは自分のチームのテーブルとログまでです。正解の直し方（`dynamodb:Scan` を足す）や `dynamodb:*`・`Resource: "*"` での解答は、この範囲内なので動きます。
- 参加者は CloudShell を使えません。ハンズオンには不要です。
- コンソールのあちこちに「権限がありません」という赤い表示が出ることがあります。ハンズオンで使わない機能の表示なので、気にしなくて大丈夫と伝えてください。

### 4. チーム専用のアプリ URL を作る

```bash
./scripts/print-urls.sh https://sho-taka4423.github.io/aws-cafe-serverless-handson/app/index.html $TEAMS
```

次のように、チームごとのアプリ URL が表示されます。環境IDと API の URL が入っているので、参加者はこの URL を開くだけで始められます。

```
環境ID	アプリURL
team01	https://sho-taka4423.github.io/aws-cafe-serverless-handson/app/index.html?env=team01&api=https%3A%2F%2Fxxxxxxxxxx.execute-api.ap-northeast-1.amazonaws.com%2Fprod
...
```

アプリと投影画面の公開先は次のとおりです。運営が置き場所を用意する必要はありません。

| 画面 | URL |
|---|---|
| お客様アプリ | https://sho-taka4423.github.io/aws-cafe-serverless-handson/app/index.html |
| ローカル版 | https://sho-taka4423.github.io/aws-cafe-serverless-handson/app/index.html?local=1 |
| カウントダウン | https://sho-taka4423.github.io/aws-cafe-serverless-handson/ops/countdown.html?min=70 |

GitHub Pages は `main` ブランチの内容をそのまま公開しています。リポジトリに push すると、数分で公開中の画面にも反映されます。

別の場所（S3 の静的ウェブサイトホスティングや Amplify Hosting など）に置きたい場合は、`app/index.html` をそのまま置けば動きます。1 ファイルで完結した静的 HTML です。どこに置く場合も、アプリと API は別オリジンにしてください。同じオリジンだと CORS が起きず、#3 の学びがなくなるためです。GitHub Pages も含め、ふつうに置けば自然に別オリジンになります。

### 5. 参加者に情報を配る

3 と 4 の出力をスプレッドシートなどにまとめ、チームごとに次の 5 つを配ります。

| 項目 | 出どころ | 例 |
|---|---|---|
| 環境ID | 3・4 の出力 | `team01` |
| ログイン URL | 3 の出力（全チーム共通） | `https://123456789012.signin.aws.amazon.com/console` |
| ユーザー名 | 3 の出力 | `aws-cafe-team01` |
| パスワード | 3 の出力 | （16 文字） |
| アプリ URL | 4 の出力 | `https://sho-taka4423.github.io/...?env=team01&api=...` |

あわせて、参加者に次のことを伝えてください。

- ログイン URL を開くと、アカウント ID が入力済みのサインイン画面になる。ユーザー名とパスワードを入れてログインする
- ログインした直後は、リージョンが東京以外になっていることがある。画面右上で「アジアパシフィック（東京）」に切り替える
- 触るのは、自分の環境IDが名前に入ったリソースだけ
- コンソールのあちこちに「権限がありません」という赤い表示が出ることがあるが、ハンズオンで使わない機能なので気にしなくてよい

ここからは参加者向けの手順書 [01. はじめに](docs/01-getting-started.md) から進めます。

### 6. リハーサル（推奨）

1 チーム分を使い、手順書どおりに直せるかを通しで試しておくと安心です。

```bash
./scripts/fix-environment.sh team01        # 全部直す
./scripts/verify.sh team01                 # ✅ ×3 を確認
# アプリで #1〜#4 のクリア判定 → 開店成功画面を確認
./scripts/break-environment.sh team01      # 当日用に壊し直す
```

アプリのクリア状態とヒントは、ブラウザに保存されています。リハーサルのあとは、チーム専用 URL の末尾に `&reset=1` を付けて一度開くと消せます。

## 当日の進行（全体 120 分 / ハンズオン約 100 分）

| 時間 | 内容 | 画面 |
|---|---|---|
| 0:00–0:10 | オープニング、ストーリー紹介。まずローカル版で「本来はこう動くお店」を見せてから、「これを AWS に載せたら動かなくなった」と店長の悲鳴につなげると盛り上がる | `app/index.html?local=1` |
| 0:10–0:20 | お店に例えたサービス解説（[00](docs/00-story-and-architecture.md)）、ログインとアプリを開く（[01](docs/01-getting-started.md)） | スライド |
| 0:20–1:30 | チャレンジタイム（70 分） | `countdown.html?min=70` |
| 1:30–1:45 | 答え合わせ（[解答と解説](docs/answers.md)） | スライド / コンソール実演 |
| 1:45–1:55 | ふりかえり（開店成功したチームの紹介、詰まったところの共有など） | |
| 1:55–2:00 | 片付けの案内、アンケート | |

### カウントダウン画面

`ops/countdown.html?min=70`（https://sho-taka4423.github.io/aws-cafe-serverless-handson/ops/countdown.html?min=70）を開くと、すぐにカウントダウンが始まります。画面の下にマウスを乗せると操作ボタンが出て、一時停止や 5 分延長ができます。残り 5 分で数字が赤く点滅し、0 になると「開店！🎉」に変わります。

### 進行のコツ

15 分たっても #1 で止まっているチームが多いようなら、全体に「まずログを見てみよう」と声をかけてください。

#2 は、IAM を正しく直しても数分はエラーが続くことがあります。詳しくは下のトラブル表に書きました。運営の検証でもここで一度ハマったので、開始前に「直したのにエラーが続くときはヒント3を見てね」と伝えておくと混乱が減ります。

#3 の CORS はいちばん難しいチャレンジです。原因がログに出ないので、開発者ツールを開くという発想がないと手が止まります。手順書に開き方は書いてありますが、止まっているチームには「ブラウザの中を見てみよう」と声をかけてください。CORS を有効にしたあとの「API のデプロイ」忘れでも詰まりやすいはずです。

## 想定トラブルと対処

| 症状 | 原因と対処 |
|---|---|
| #2 で IAM を正しく直したのに、数分間 AccessDenied が続く | 起動中の Lambda 実行環境に新しい権限が届くまで、検証では約 4〜5 分かかった（3回測って、いずれも4分半前後）。待つか、Lambda の環境変数を 1 つ追加して保存すればすぐ反映される。運営が直すなら `./scripts/fix-environment.sh <チーム> 2`（実行環境の作り直しまで自動でやる） |
| #3 で CORS を有効にしたら「2 メソッドの CORS ヘッダーを更新できませんでした」と赤いエラーが出た | 今のテンプレートでは出ない。`GET` / `POST` に 200 のメソッドレスポンスと統合レスポンスを定義して対策済み（2026-11-15 に検証）。出た場合は対策前のテンプレートで作った環境なので、`/orders` の下に `OPTIONS` ができていれば問題なし。そのまま「API をデプロイ」へ進んでもらう |
| #3 で「デプロイできた」と思ったのに直っていない | 画面上部の通知は前の操作の結果が残っていることがある。ステージ `prod` のデプロイ履歴か、`/orders` の下の `OPTIONS` を見て確かめる |
| #3 で CORS を有効にしたのに直らない | 「API をデプロイ」をしていないか、デプロイ直後でまだ反映されていない。反映には数十秒かかる。ステージが `prod` かも見る |
| #1 でコードを直したのに直らない | 「Deploy」を押していない |
| #2 で `Resource` を `*` や `dynamodb:*` にして直した | 動くのでクリアでよい。答え合わせで最小権限の話をする |
| アプリに「お店の URL が指定されていません」と出る / 別の環境につながっている | チーム専用 URL をまるごと開き直す。URL を開くたびに接続先が上書きされる |
| 前の人のクリア状態やヒントが残っている | チーム専用 URL の末尾に `&reset=1` を付けて開く |
| どうしても進めないチームがいる | `./scripts/fix-environment.sh <チーム> 1`（2 / 3）で、そのチャレンジだけ直せる |
| 環境ごと壊してしまった | まず `./scripts/fix-environment.sh <チーム>` を試す。だめなら `aws cloudformation delete-stack --stack-name aws-cafe-<チーム>` でスタックを消し、削除が終わってから `deploy.sh` → `break-environment.sh` で作り直す。テンプレートが同じだと、`deploy.sh` を再実行しただけでは手で変えた部分は元に戻らないので注意 |
| `break-environment.sh` が TooManyRequests で失敗した | API Gateway のデプロイ API のレート制限に当たっている。スクリプトは自動で再試行するが、それでも失敗したチームだけ再実行すればよい |

## 片付け（CloudShell）

イベントが終わったら、アプリのスタックと IAM ユーザーのスタックを消します。DynamoDB テーブルや Lambda、ユーザーとパスワードも一緒に消えます。

```bash
for t in $TEAMS; do
  aws cloudformation delete-stack --stack-name aws-cafe-user-$t
  aws cloudformation delete-stack --stack-name aws-cafe-$t
done
```

数分たったら、CloudFormation コンソールで `aws-cafe-` で始まるスタックが残っていないことを確かめてください。

## 料金

DynamoDB はオンデマンド、Lambda と API Gateway はリクエスト課金なので、ハンズオンで触る程度ならごく少額で済みます。無料利用枠に収まる場合もありますが、正確な金額はアカウントの状況しだいなので不明です。使い終わったらスタックを消してください。
