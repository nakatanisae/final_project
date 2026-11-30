# English Diary

**Write a diary in English → get AI corrections → save useful phrases → review them on a spaced-repetition schedule** — all in one app.

English Diary is a writing-practice app for Japanese learners of English. Users can write freely, even mixing Japanese and English, and the AI rewrites the entry into natural English with feedback. The phrases they want to remember are then brought back for review right when they are about to forget them.

> 🇯🇵 The UI and AI feedback are in Japanese because the target users are Japanese learners. A Japanese version of this README is available in [README.ja.md](./README.ja.md).

## Demo

🔗 **Live app:** https://final-project-d423.onrender.com

> Hosted on Render's free plan, so the first load may take 30–60 seconds while the server wakes up.

### Test account

| Field | Value |
| --- | --- |
| Email | test@example.com |
| Password | test12345678 |

---

## Why I built it

To expand my own English expression, I used to write a diary, have Gemini correct it, copy useful phrases into a notebook, and review them later. This had two problems:

- I had to switch between Gemini, a notebook, and a calendar for every correction, note, and review.
- I had to manage review timing myself, which made the habit hard to keep.

In my previous job, moving from paper notes to OneNote made information searchable and greatly improved my efficiency. I applied the same idea here: **put the whole learning loop in one place and let the app manage review timing**, so busy learners can stay consistent.

**Target user:** intermediate learners who can already express their opinions in English but keep using the same expressions — typically working professionals who study for about an hour on weekday evenings.

## Features

| Feature | Description |
| --- | --- |
| AI diary correction | The Gemini API rewrites a mixed Japanese/English diary entry into natural English and returns feedback in Japanese |
| Phrase suggestions | The AI suggests three phrases worth learning; users pick which ones to save (up to 3 per entry) |
| Spaced-repetition review | Saved phrases are quizzed at increasing intervals; the next review date adjusts based on correct/incorrect answers |
| Practice writing | Users write a short passage using the day's review phrases, and the AI checks whether they are used naturally |
| Review calendar | A monthly calendar shows upcoming reviews and the days a diary was written |
| History | Browse all saved phrases and past diary entries |
| Account | Sign up, log in, and update email and password |

### Learning flow

```mermaid
flowchart LR
    A[Write a diary<br>JP/EN mixed OK] --> B[Gemini API corrects<br>+ suggests phrases]
    B --> C[Save phrases<br>up to 3]
    C --> D[Quiz on review date]
    D -->|Correct| E[Longer interval]
    D -->|Incorrect| F[Shorter interval]
    E --> D
    F --> D
```

## Tech stack

| Category | Technology |
| --- | --- |
| バックエンド | Ruby 4.0 / Ruby on Rails 8.1 |
| フロントエンド | Hotwire（Turbo / Stimulus）/ Tailwind CSS |
| データベース | PostgreSQL（Supabase） |
| 認証 | Sorcery |
| 外部API | Gemini API（ruby-openai経由でOpenAI互換エンドポイントを利用） |
| テスト・品質 | RSpec / FactoryBot / SimpleCov / Bullet / RuboCop |
| CI/CD | GitHub Actions |
| Hosting | Render |

## Technical highlights

### 1. Spaced-repetition scheduling (SRS)

Each saved phrase has a review stage and a next review date. The interval grows with each stage:

| Stage | 0 | 1 | 2 | 3 | 4 |
| --- | --- | --- | --- | --- | --- |
| Days until next review | 1 | 3 | 7 | 14 | 30 |

- **Correct:** move up one stage (max: 4)
- **Incorrect:** move down one stage (min: 0)

A wrong answer drops the phrase by only one stage instead of resetting it to zero, because starting over after a single mistake tends to hurt motivation. The intervals live in one constant (`UserPhrase::REVIEW_STAGES`), so adding a stage is a one-line change.

### 2. Service objects for separation of concerns

Date calculations and API calls are extracted into service objects, keeping controllers thin and making the logic easy to unit-test.

| Class | Responsibility |
| --- | --- |
| `ReviewScheduleInitializer` | Sets the first review date when a phrase is saved |
| `ReviewResultService` | Calculates the next stage and review date from a review result |
| `PhraseSaveService` | Normalizes phrases (deduplication, 3-item limit) and saves them |
| `GeminiCorrectionService` | Sends the diary to the Gemini API and stores the result |
| `ReviewCalendarBuilder` | Groups scheduled reviews by date for the calendar view |

### 3. Treating AI output as structured data

The Gemini API is instructed to **respond in JSON** (corrected text, feedback, and three suggested phrases), so the app can store and render the result directly. Diary correction and practice-writing correction use different prompts. If the API call fails, the diary entry is still saved and the user sees an error message.

### 4. Data model

Phrases (`phrases`) are stored separately from each user's learning progress (`user_phrases`), so the same phrase saved by many users is not duplicated. A unique constraint on `user_id` + `phrase_id` prevents a user from saving the same phrase twice.

```mermaid
erDiagram
    users ||--o{ diaries : writes
    users ||--o{ user_phrases : has
    phrases ||--o{ user_phrases : "is learned in"

    users {
        string name
        string email
        string crypted_password
    }
    diaries {
        text content
        text corrected_text
        text feedback
        jsonb suggested_phrases
    }
    phrases {
        string content
    }
    user_phrases {
        integer review_stage
        date next_review_date
        boolean review_completed
    }
```

### 5. テストとCI

- RSpecで、モデル・リクエスト・Service Objectのテストを書いています
- プルリクエストを作るたびに、GitHub Actionsで **RuboCop → アセットのビルド → RSpec** が自動で実行されます
- Bulletを使って、N+1クエリを開発中に検知しています

## 今後の改善予定

- **復習完了フラグの見直し**：完了の判定は次回の復習日だけで行えるため、`review_completed` フラグは冗長になっています。最後に復習した日（`last_reviewed_on`）を持つ設計に変えて、「今日の進捗」を表示できるようにする予定です
- **保存フレーズの検索機能**
- **フロントエンドのReact（Next.js）化**
- **学習を習慣化するためのリマインド通知**

## 開発について

- **開発期間**：2026年7月〜10月（RUNTEQ卒業制作）
- **AIツールの活用**：Cursorを活用しつつ、生成されたコードは読んで理解し、説明できる状態にすることを意識して開発しました
- **画面遷移図**：[Figma](https://www.figma.com/design/4TZx4K0V8tFzPrwdDqJfku/RUNTEQ_Final-project?node-id=0-1&p=f&t=nPtlhmujsjpgtzMD-0)

---

<details>
<summary><b>企画時の設計資料（課題整理・ユーザー像・競合調査・技術選定）</b></summary>

## 1. 課題の整理

### 表に見えている困りごと

* 学んだフレーズを毎回別のノートやツールに書き写すのがめんどくさい

### 本当に解決したい課題は何か

* 分からない、あるいは新しいフレーズに出会った際に、調べる・記録する行動に余計な時間がかかっている。
* なぜ時間がかかるのか？ ➔ Geminiや単語検索ページ、記録用ノートなどを行き来しなければいけないから。
* なぜ行き来するのか？ ➔ 日記執筆、添削、フレーズのインプット、復習のサイクルが1つの環境で完結していないから。
* **本当に解決したい課題：** 忙しい日常の中でも勉強時間を徹底的に効率化し、無駄な摩擦（手間）をなくすことで、挫折せずに英語学習を継続したい。

## 2. 想定ユーザーについて

### 想定しているユーザー

#### 年齢・スキル設定

* **年齢・ターゲット像：** 20代〜30代の社会人。TOEIC 800点程度。自分の意見を伝えることはできるが、いつも同じ表現ばかり使ってしまう中級レベルの英語学習者。学生時代に留学経験があり、今後のキャリア（仕事）でも英語を使用する機会を見据え、さらに表現の幅を広げたいと考えている。
* **選定理由：** 若い年代はデジタルツールへのアレルギーが少なく、アプリを用いた学習習慣の構築に抵抗がないため。また、中級レベル特有の「映画を見て気になった表現をメモする」「難しい本を読みながら単語を調べる」といった、属人化しがちで効率の悪い学習方法から脱却したいという強いニーズを抱えているため。

#### 生活・状況設定

* **生活・状況：** 平日は残業が多く、帰宅は20時以降。平日の夜に約1時間の英語学習時間を確保している。一人暮らしであり、休日は家事やプライベートな時間に充てたいため、平日の学習効率を最大化したい。
* **選定理由：** 手書きノートによる復習は、ページをめくって振り返る手間と時間がかかるため、忙しい社会人のライフスタイルに合いません。本アプリでは、日記を書くフローの中に「過去のフレーズを使った練習問題」が組み込まれるため、復習にかける管理コストを減らせます。また、同一アプリ内で保存まで完結するため、転記の手間を省き勉強時間を大幅に効率化できます。

#### 環境設定

* **環境：** 自宅のPCを使い、夜の決まった時間（21時〜22時）に英語日記を書いている。これまではGemini、Excel、辞書ツールなど、複数のアプリやタブを同時に開いて作業していた。
* **選定理由：** 複数アプリの往復というハードルを、1画面で「日記入力」「添削」「新表現の提案」「練習問題」が完結するUXによって解消します。

### 自分とユーザーの距離

* **自分自身**
* **理由：** 現在まさに自分自身が中級から上級へステップアップするための英語日記学習を行っており、複数ツールの往復や復習管理の難しさに強い課題感を抱いている当事者だからです。

### 実際に使われる可能性について（需要・存在確認）

* **最初の一歩として使ってくれそうな人は誰か：** 英文添削にGeminiなどのLLMを使用している（または使用経験がある）ものの、フレーズが蓄積・復習できず表現のマンネリ化に悩んでいる学習者。
* **その人は、どんな場面でこのアプリを思い出すか：** 毎晩、日記を書くタイミング。
* **今の生活の中で、代わりに使っているものは何か：** Gemini（単体利用）、転記用のノートもしくはExcel、カレンダーアプリ（復習のリマインド用）
* **それを置き換えてまで使う理由はあるか：** Gemini単体には表現の保存・振り返り機能がなく、Excel等へエクスポートする往復の手間が発生するためです。また、保存できたとしても復習のタイミングが自己管理になってしまい知識として定着しにくいという弱点があります。

### ユーザーがサービスを導入して利用するまでのイメージ

* **きっかけ：** 「LLMでの添削管理がめんどくさい」「学んだ表現をいつも忘れてしまう」という不満を感じたタイミング。
* **導入の第一歩：** アカウント登録後、すぐに日記入力フィールドが用意されたメイン画面へアクセス。初期設定の負荷なく利用を開始できます。
* **利用を続ける理由：** 1つのアプリで全学習プロセスが完結する手軽さ。そして、アプリが自動で「忘れかけたベストなタイミング」で復習を出題してくれるため、自己管理のストレスなく英語力の伸びを実感できるからです。

## 3. 既存サービス・競合調査

### 似たサービスの調査

* **サービス名：** Gemini
* **できること：** 日本語交じりの英語を自然な英語に変換・添削し、変更点を太字で分かりやすく提示してくれる。
* **課題点：** 添削内容や学んだフレーズをストックしておく保存機能がない。

### それでも自分が作りたい理由

* フレーズの保存機能がないため、学習資産として蓄積できない点。
* 学んだフレーズの復習タイミングを通知・管理してくれる機能がなく、全てユーザー個人の管理能力に依存してしまっている点に強い違和感と不満を覚えたためです。

### 差別化を「体験価値」で表現する

表現のマンネリ化に悩む英語学習者が、夜の限られた1時間の中で、ツールの往復やスケジュール管理の手間をなくし、**1つのアプリで効率的に新しい表現をインプット・定着させられる体験。**

## 4. このサービスで提供したい価値

### ユーザーの変化

* **行動の変化：** Gemini、Excel、ノートの往復がなくなり、夜の貴重な1時間を「執筆」と「定着のためのアウトプット」だけに集中できるようになる。
* **気持ちの変化：** 「復習しなきゃいけないけれどめんどくさい」という心理的負担から解放され、アプリが出題する問題に答えるだけで表現が身につくため、毎日の学習が楽に、楽しくなる。
* **考え方の変化：** 英語表現を増やすためには、大量のフレーズを闇雲にノートへ書き溜めることではなく、「厳選した3つの表現を、適切な間隔（忘却曲線）で反復してアウトプットすること」が近道であると確信する。

### 価値を一文で表す

簡単な英語の読み書きができる人が、**アプリの往復や復習管理の手間をなくしながら、使える英語表現のバリエーションを効率的に増やせるサービス。**

## 5. 技術選定の比較検討

#### フレームワークの比較

| 候補 | 採用/不採用 | 理由 |
| --- | --- | --- |
| **Ruby on Rails (+ Hotwire)** | **採用 (MVP)** | カリキュラムの延長で最も開発スピードが早く、Turbo などを活用することで「1画面で完結するUX」をJavaScriptを最小限に抑えて実現できるため。 |
| **React** | **不採用 (本リリース以降)** | 市場価値が高く挑戦したい技術だが、Rails APIモードとの組み合わせは認証等の開発難易度が上がり、8月末の納期に間に合わないリスクがあるため、まずはHotwireでコア価値を検証した後のリプレイス対象とした。 |
| **Vue.js** | **不採用** | 学習コストは低いが、現在の転職市場における求人数や、将来的なSupabaseとの親和性を考慮した結果、Reactを選んだため。 |

#### DBの比較
quiexit

| 候補 | 採用/不採用 | 理由 |
| --- | --- | --- |
| **PostgreSQL (Supabase)** | **採用** | 忘却曲線アルゴリズムに基づく日付計算や条件検索に適したRDBであるため。また、将来フロントエンドをReact化する際、Supabaseの認証機能（Supabase Auth）を活用でき、移行コストを抑えられるため。 |
| **MySQL** | **不採用** | 一般的なWebサイトには適しているが、将来的なSupabaseへの移行パスを考慮し、同じPostgreSQLを内包するSupabaseを選んだため。 |

#### デプロイ先の比較

- RSpec tests cover models, requests, and service objects.
- Every pull request runs **RuboCop → asset build → RSpec** on GitHub Actions.
- Bullet detects N+1 queries during development.

## Planned improvements

- **Rethink the review-completed flag:** completion can be derived from the next review date alone, so `review_completed` is redundant. I plan to store `last_reviewed_on` instead, which also enables a "today's progress" view.
- **Search for saved phrases**
- **Rebuild the frontend in React (Next.js)**
- **Reminder notifications** to support daily habits

## About this project

- **Development period:** July–October 2026 (final project at RUNTEQ, a Japanese programming bootcamp)
- **AI-assisted development:** I used AI coding tools (Cursor) throughout, making sure I read, understood, and could explain every piece of generated code before committing it.
- **Screen flow diagram:** [Figma](https://www.figma.com/design/4TZx4K0V8tFzPrwdDqJfku/RUNTEQ_Final-project?node-id=0-1&p=f&t=nPtlhmujsjpgtzMD-0)
