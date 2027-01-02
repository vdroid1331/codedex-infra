# CodeDex

An online judge like LeetCode: submit code in C, C++, Go, Java, Python, JavaScript, TypeScript, Kotlin, SQL (PostgreSQL and MySQL), Pandas, PyTorch or Bash, watch it being judged live, and get a verdict. Around it are contests, study plans, practice interviews, discussions, coding together, AI feedback and an admin panel.

Each service has its own repository. This one explains how they fit together and how to run them.

**Contents:** [Quick start](#quick-start) · [What it can do](#what-it-can-do) · [Tech stack](#tech-stack) · [Architecture](#architecture) · [Using it](#using-it) · [Settings](#settings) · [Problems and seeding](#problems-and-seeding) · [MongoDB Atlas](#mongodb-atlas) · [Commands](#commands) · [Logs](#logs) · [Tests](#tests) · [Working on a service](#working-on-a-service) · [How it works](#how-it-works) · [Deploying it for free](#deploying-it-for-free) · [When something goes wrong](#when-something-goes-wrong)

## Quick start

You need Docker, Git and OpenSSL, about 16 GB of disk space, and 6 GB of memory for Docker.

```bash
git clone https://github.com/vdroid1331/codedex-infra.git
cd codedex-infra
make setup
make up
```

Then open http://localhost:8080. `make setup` clones the other repositories next to this one and makes a `.env` with new keys. It is safe to run again: it adds what is new and changes nothing else. `make` alone lists all commands. Without `make`, use `./scripts/setup.sh` and `docker compose up --build --detach`.

The first start adds 2,612 problems: 39 samples, 25 of them about databases, 655 in Python about machine learning, language processing, maths, data pipelines, applications with language models and work at customers, 20 about tables for data engineers and analysts, 31 about servers, 41 about pages, 100 about the design of classes, the logic of mobile apps and the tools of engineers, 37 about the design of systems, 74 about behavior, and 1,615 other questions without code. It also adds 46 study plans. It downloads and builds the compiler images in the background: the first submission in each language waits for its image.

If a port is taken, change it in `.env`. All ports are only open to your own computer.

| Address | What |
|---|---|
| http://localhost:8080 | The app, through the gateway |
| http://localhost:8080/admin | The admin panel, for those who may use it |
| http://localhost:8025 | Emails that CodeDex sent. None of them leaves your computer |
| http://localhost:8026 | Test payments, where they can be refunded |
| http://localhost:3000/health to 3005 | What each service depends on, and whether it works |

## What it can do

- **Judge** code in thirteen languages, each submission in a container of its own, with the verdicts AC, WA, TLE, MLE, RE, CE and IE.
- **Live progress** over WebSockets, and **Run** with the sample tests or your own input.
- **Accounts** with email, Google or GitHub, two-factor login, sessions that can be ended, roles and permissions.
- **Practice**: search and filters, problem of the day, streaks, badges, coins, bookmarks, notes, lists and study plans, as cards with covers. With the imported problems, there are 151: two to start with, one about behavior, 33 for all rounds of an interview, eleven for the roles SDE intern, SDE 1, SDE 2, data engineer, data analyst, AI engineer, backend engineer, frontend engineer, ML engineer, forward deployed engineer and mobile engineer, three about software and system design, nine for aptitude, logic, language and CS basics, 18 for techniques such as sliding windows, backtracking and union find, 20 about data science, machine learning, language processing and maths, 24 known ones, such as those of LeetCode, NeetCode and Striver, and one for each of 30 companies. Another tab has 33 plans of what companies asked in the last six months, with the topics that was about.
- **Machine learning**: 546 problems from linear algebra, A/B tests and regression to language and diffusion models, with formulas, for NumPy and PyTorch. 266 of them are the central idea of a research paper, and 45 are the open course "Build an LLM from Scratch" by TensorTonic.
- **Software design**: 41 problems such as a parking lot, a game of chess and a rate limiter, and the 23 design patterns, each with an article and a task. Tests check what the methods return, in eight languages. Class diagrams and a checklist are for the design itself.
- **Mobile apps**: 24 problems such as an outbox for work without a connection, a list that makes only the rows that can be seen, and links into an app. Written in Kotlin or any of the seven other languages. An emulator isn't needed.
- **Everyday engineering**: 12 problems in which you build a small `git bisect`, a diff, a `.gitignore`, a `make` or a mock, and 68 questions and cases about Git, tests, debugging, reviews, the command line and releases.
- **Pages**: 41 problems in HTML, CSS, JavaScript and React, with a preview and tests that run in your browser, also in the width of a phone.
- **System design**: 37 questions such as a URL shortener, a chat, a payment system and video recommendations, in seven steps from the requirements to the trade-offs. The estimates are checked, the board is for drawing, and there is a model answer with a diagram. Also as a practice interview of 45 minutes, in which an AI asks.
- **Learn**: 13 roadmaps, such as DSA from zero, SDE intern in 8 weeks, one for each role and one week before an interview, and 49 short articles with a quiz. A step of a roadmap counts what was read and solved, or can be skipped.
- **Projects**: 24. Three run in the sandbox of the judge: an API for bookmarks in Node.js, a data pipeline and a gateway for language models in Python. You write several files, start the program, and the judge tests each milestone. Three more are built in the browser: a timer, an app for expenses with React, and a small spreadsheet. All six have files that save themselves, and the last three also have a preview, and can be downloaded as a ZIP that runs with Vite. 18 are for your own computer, two for each track, such as a URL shortener, a kanban board, a data pipeline and a small judge. Each has milestones with a checklist, hints, and the articles and problems that help. A finished one can be shown to others and on the profile. Of code elsewhere, CodeDex only keeps the address, and never opens it.
- **Behavior and HR**: 74 questions from "Tell me about yourself" to the salary, each with a good and a weak answer, typical mistakes and a checklist. A private bank for your own stories, which you link to the questions they answer.
- **1,615 questions** with options, a number or a written answer, about aptitude, logic, language, CS basics, the output of code, system design and behavior. Some have other numbers for each user and day, some have charts. **Timed tests** with marks and a review.
- **Contests** with frozen standings, ratings, virtual contests and a check for copied code. **Practice interviews** with a score.
- **Interview loops**: 31, each with all rounds and a report at the end. 11 are for roles, two are for a weekend and for campus placements, and 18 are for companies such as Amazon, Google and TCS, as candidates have reported them, with sources. None of them is official.
- **Discussions**, votes, reports and moderation. **Notifications** live and by email.
- **Coding together** in one editor.
- **AI feedback**: hints, explanations, reviews, and advice on written answers and stories by a free Gemini model. Off without a key.
- **Admin panel**: write, validate, review and publish problems, users, roles, queues, settings, and an audit log.

## Tech stack

| Part | What is used |
|---|---|
| Frontend | React 18, TypeScript, Vite, Tailwind CSS with DaisyUI, TanStack Query, React Router, Monaco and Ace editors, Yjs, Socket.io client |
| Services | Node.js 24. Express for problems, the evaluator and sockets, Fastify for accounts, submissions and AI. TypeScript or JavaScript |
| Data | MongoDB 8 with Mongoose, one database per service. Redis 8 for queues, pub/sub, caches, limits and standings |
| Messages | BullMQ queues, Redis pub/sub, Socket.io, REST between services |
| Judge | Docker containers through dockerode. GCC 14, Java 21, Python 3.12, Node.js 24, Go, PostgreSQL 18, MySQL 9, Kotlin 2.5, Pandas, PyTorch 2, Bash 5 |
| Security | Ed25519 access tokens (jose), Argon2id passwords, TOTP, checks of all input with Zod, clean HTML with sanitize-html |
| AI | Gemini, OpenAI as an option, behind one interface |
| Operation | Docker Compose, Nginx gateway, pino logs, Mailpit, GitHub Actions |
| Tests | Node's test runner, a full test of the running system, Playwright |

Everything runs for free on your own computer.

## Architecture

```mermaid
flowchart TB
    browser["Browser<br/>React app"]
    gateway["Nginx gateway :8080<br/>routes, limits, request ids"]
    browser -->|"HTTP and WebSocket"| gateway

    gateway --> web["Web<br/>static files"]
    gateway --> auth["Auth :3004<br/>accounts, premium,<br/>notifications"]
    gateway --> problem["Problem :3000<br/>problems, lists,<br/>discussions"]
    gateway --> submission["Submission :3001<br/>submissions, contests,<br/>interviews"]
    gateway --> socket["Socket :3003<br/>live updates,<br/>coding together"]
    gateway --> ai["AI :3005<br/>hints, reviews"]

    submission <-->|"queues"| redis[("Redis<br/>queues, pub/sub,<br/>caches, limits")]
    redis <-->|"jobs, verdicts"| evaluator["Evaluator :3002<br/>judges code"]
    evaluator -->|"starts"| sandbox["One container<br/>per submission"]
    redis -->|"pub/sub"| socket
    ai <--> redis
    ai --> gemini["Gemini API"]

    auth & problem & submission & ai --> mongo[("MongoDB<br/>a database for each")]
```

The gateway is the only way in. Services call each other over REST when they need an answer now, use queues for work that must not get lost, and pub/sub for live updates that may.

| Repository | What it does | Port |
|---|---|---|
| [codedex-auth-service](https://github.com/vdroid1331/codedex-auth-service) | Accounts, logins, permissions, notifications and premium (TypeScript, Fastify, MongoDB) | 3004 |
| [code-dex-problem-service](https://github.com/vdroid1331/code-dex-problem-service) | Problems and their test cases (Express, MongoDB) | 3000 |
| [codedex-submission-service](https://github.com/vdroid1331/codedex-submission-service) | Accepts submissions, saves verdicts, runs contests and interviews (Fastify, MongoDB) | 3001 |
| [code-dex-evaluator-service](https://github.com/vdroid1331/code-dex-evaluator-service) | Runs code in Docker containers (TypeScript, Express) | 3002 |
| [codedex-socket-server](https://github.com/vdroid1331/codedex-socket-server) | Pushes progress, verdicts and notifications to the browser, and connects those who code together (Socket.io) | 3003 |
| [codedex-ai-service](https://github.com/vdroid1331/codedex-ai-service) | Explains failures, gives hints and reviews code with a language model (TypeScript, Fastify, MongoDB) | 3005 |
| [CodeDexFrontend](https://github.com/vdroid1331/CodeDexFrontend) | React app | 5173 |
| [codedex-shared](https://github.com/vdroid1331/codedex-shared) | Message formats and server code that the services share | |
| codedex-infra | This repository: Docker Compose, the Nginx gateway, a test payment provider and the full test | 8080 |

### What happens when you submit

```mermaid
sequenceDiagram
    autonumber
    actor User as Browser
    participant S as Submission service
    participant P as Problem service
    participant R as Redis
    participant E as Evaluator
    participant W as Socket service

    User->>S: POST /api/v1/submissions
    S->>P: driver code of the problem
    S->>S: save as PENDING
    S->>R: job in SubmissionQueue
    S-->>User: 201 with the id
    R->>E: next job
    E->>P: tests, unless this version is cached
    E->>E: container: compile once, run each test
    E-)R: progress (pub/sub)
    R-)W: progress
    W-)User: 3 of 20 tests
    E->>R: verdict in EvaluationQueue
    R->>S: verdict
    S->>S: save it, the first one counts
    S->>W: POST /sendPayload
    W-)User: Accepted
```

### What happens when you log in

```mermaid
sequenceDiagram
    autonumber
    actor User as Browser
    participant A as Auth service
    participant O as Any other service
    participant R as Redis

    User->>A: email and password
    A->>A: check the Argon2id hash
    A-->>User: access token (15 minutes), refresh token as HttpOnly cookie
    User->>O: request with the access token
    O->>O: check the signature with the public key
    O->>R: was this token or session ended early?
    O-->>User: answer
    User->>A: POST /refresh with the cookie
    A->>A: replace the refresh token. If an old one comes back, end the session
    A-->>User: new access token
```

### Life of a submission

```mermaid
stateDiagram-v2
    [*] --> PENDING: saved, job added
    PENDING --> RUNNING: evaluator starts
    RUNNING --> Verdict: AC, WA, TLE, MLE, RE or CE
    PENDING --> PENDING: lost job is queued again
    RUNNING --> PENDING: evaluator crashed
    PENDING --> IE: lost 3 times
    Verdict --> [*]
    IE --> [*]
```

## Using it

1. **Make an account** at http://localhost:8080/register. Open the email at http://localhost:8025 and click its link.
2. **Solve a problem**: choose one, write code, press **Run** to try the samples and **Submit** to be judged. The result appears live. Every submission has a page, from which its code can go back into the editor. **Problem list** next to the logo opens all problems beside the current one, and the arrows lead to the previous and the next.
3. **Become an admin**: turn on two-factor login in the settings with an authenticator app, then run

   ```bash
   docker compose exec auth node dist/cli.js roles you@example.com super-admin
   ```

   and log in again. The admin panel is at http://localhost:8080/admin. Without two-factor login, the role gives no permissions.
4. **Write a problem** in the admin panel: statement, code around the solution, reference solution and tests. Validate it, ask for a review and publish it.
5. **Hold a contest**: reserve problems, make the contest, let users register. Update the ratings after the end.
6. **Try premium**: buy it on the premium page and choose how the test payment ends. No money moves.
7. **Turn on AI feedback**: put a `GEMINI_API_KEY` into `.env`, or `AI_MOCK=true` for made-up answers, and run `docker compose up --detach`.
8. **Code together**: open a room on the page of a problem and send its link to another user.

If an admin has changed any setting before an update that brings new languages, those stay off until they are turned on at http://localhost:8080/admin/judge. Sample problems get the new languages by themselves, unless somebody changed them.

## Settings

All of them are in `.env`, which `setup.sh` makes and Git ignores. After a change, run `docker compose up --detach`. Put values with special characters in single quotes.

| Variable | Needed | What it does |
|---|---|---|
| `INTERNAL_API_KEY` | made by `setup.sh` | Services prove with it who they are |
| `AUTH_SECRET` | made by `setup.sh` | Encrypts signing keys and two-factor secrets in the database. **Keep it**: without it, they can't be read |
| `PAYMENT_KEY`, `PAYMENT_WEBHOOK_SECRET` | made by `setup.sh` | For the test payments |
| `GEMINI_API_KEY` | no | Turns on AI feedback. Free at https://aistudio.google.com/apikey |
| `AI_MOCK` | no | `true` gives made-up AI answers without a key |
| `AI_PER_MINUTE`, `AI_USER_DAILY_LIMIT`, `GEMINI_…_LIMIT` | no | Keep the AI below the free limits |
| `WORKER_CONCURRENCY` | no | How many submissions are judged at once. 2 by default |
| `AUTH_DB_URL`, `PROBLEM_DB_URL`, `SUBMISSION_DB_URL`, `AI_DB_URL` | no | Databases somewhere else, see [MongoDB Atlas](#mongodb-atlas) |
| `PUBLIC_URL` | no | Where the browser opens the app, if not at `http://localhost:8080` |
| `SMTP_URL`, `MAIL_FROM` | no | Sends real emails, such as `smtp://user:password@smtp.example.com:587`. Without it, Mailpit catches them |
| `GOOGLE_CLIENT_ID`, `GITHUB_CLIENT_ID` and their `_SECRET` | no | Login with Google and GitHub, see the [README of the auth service](https://github.com/vdroid1331/codedex-auth-service) |
| `GATEWAY_PORT` and the other `_PORT` | no | Ports on this computer |

## Problems and seeding

The sample problems are added by themselves. **`make seed-all` imports everything else**, in Docker or in Atlas, whichever the app uses, and `make seed-status` says what is there.

For single steps, use the problem service. It needs Node.js 24:

```bash
cd ../code-dex-problem-service
npm install
```

The scripts write to `ATLAS_DB_URL`: from the command, or else from the `.env` of the problem service. **Always look with `--dry-run` first**: it says which database would change, and changes nothing.

```bash
export ATLAS_DB_URL=mongodb://localhost:27018/codedex_problems   # the database in Docker
npm run seed                                     # samples and study plans, also over changed ones
npm run seed -- --only-new                       # only what isn't there yet
npm run seed:leetcode -- --dry-run               # which database, and how many problems
npm run seed:leetcode                            # adds the imported problems and study plans
npm run plans:recent                             # downloads what companies asked lately. Seed afterwards
npm run seed:leetcode -- --update                # also gives older imports new tests and languages
npm run seed:leetcode -- --difficulty easy --limit 50
npm run seed:ml                                  # problems of Deep-ML, if you converted them
npm run seed:status                              # how much of all this is there
npm run images:leetcode                          # downloads the images of the statements
```

`seed:leetcode` reads `data/leetcode.json`, which has 4,156 problems with their numbers on LeetCode. It isn't in the repository, because the statements belong to LeetCode: use them only on your own computer. [How to make the file](https://github.com/vdroid1331/code-dex-problem-service/blob/main/scripts/leetcode/README.md).

`seed:ml` reads `data/ml.json`, with 154 problems of [Deep-ML](https://www.deep-ml.com). It isn't in the repository either: their license only allows educational use, and nothing that earns money. [How to make the file](https://github.com/vdroid1331/code-dex-problem-service/blob/main/scripts/ml/README.md#deep-ml).

Problems keep their ids in an update, so submissions, lists and comments stay. Problems that were changed in the admin panel are left alone.

## MongoDB Atlas

CodeDex uses the MongoDB in Docker, unless you tell it otherwise. To use the free cluster of [Atlas](https://www.mongodb.com/cloud/atlas/register):

1. Make a free cluster and a database user, and allow your address under **Network Access**.
2. Copy the connection string from **Connect → Drivers**. Characters such as `@`, `:` or `/` in the password have to be [URL-encoded](https://developer.mozilla.org/docs/Glossary/Percent-encoding).
3. Write the name of the database between the host and the `?`. Without one, MongoDB uses the database `test`.

**Seed it.** Put the address into `code-dex-problem-service/.env`:

```bash
ATLAS_DB_URL='mongodb+srv://user:password@cluster0.example.mongodb.net/codedex_problems?retryWrites=true&w=majority'
```

Then, in that folder:

```bash
unset ATLAS_DB_URL                    # or the shell's value would win over .env
npm run seed:leetcode -- --dry-run    # check that it names your cluster
npm run seed:leetcode -- --update     # import, and update what is there
npm run seed -- --only-new            # sample problems, and those about machine learning
npm run seed:ml                       # problems of Deep-ML, if you converted them
```

**Let CodeDex use it.** Put the same address into `codedex-infra/.env`, and run `docker compose up --detach`:

```bash
PROBLEM_DB_URL='mongodb+srv://user:password@cluster0.example.mongodb.net/codedex_problems?retryWrites=true&w=majority'
```

`AUTH_DB_URL`, `SUBMISSION_DB_URL` and `AI_DB_URL` work in the same way. Each needs **another database name**. The databases aren't copied: a problem has another id in each of them, so submissions and lists that belong to the problems in Docker don't fit those in Atlas. Decide before you use it for real, or start with empty ones.

**Back it up** with `make backup-atlas`, which needs nothing but Docker. Or do it by hand, and **restore it**, with the [database tools](https://www.mongodb.com/docs/database-tools/):

```bash
export ATLAS_DB_URL='mongodb+srv://...'   # the address from .env. Without it, these use a database on your computer
mongodump --uri "$ATLAS_DB_URL" --archive=backup.gz --gzip
mongorestore --uri "$ATLAS_DB_URL" --archive=backup.gz --gzip --drop   # replaces what is there
```

The [free cluster](https://www.mongodb.com/docs/atlas/reference/free-shared-limitations/) has 0.5 GB. Everything that `make seed-all` imports needs about 240 MB of it. It is paused after 30 days without a connection.

## Commands

`make` lists them. They work in `codedex-infra`, and in the folder above once `make setup` has run. `make` is already on macOS and on nearly every Linux. On Windows, use WSL.

| Command | What it does |
|---|---|
| `make up`, `make up s=problem` | Builds and starts everything, or one service |
| `make status`, `make errors` | What runs, and what went wrong |
| `make logs s="submission evaluator"` | Follows the logs of some services |
| `make restart s=auth`, `make stop`, `make down` | The data always stays |
| `make update` | Pulls every repository and starts the new versions |
| `make admin email=you@example.com` | Makes a user a super admin |
| `make secrets` | Looks for passwords and keys in what git tracks |
| `make seed-all` | Imports and updates everything in the database of the app: our own problems, those of LeetCode and Deep-ML if their files are in `data`, all study plans and the pictures. Shows first what is there, and asks |
| `make seed-status` | How much of all that is in the app |
| `make seed` | Adds missing samples and study plans |
| `make company-plans` | Downloads the newest lists of what companies asked, and updates those plans in the app. The new `recent.json` is worth a commit |
| `make seed-leetcode`, `make seed-ml`, `make seed-again` | Say which database they would change, and ask before they write |
| `make images` | Downloads the pictures of the statements |
| `make mongo db=codedex_auth`, `make redis` | Opens a database |
| `make backup` | Saves the databases in Docker to `backups/`, which Git ignores. It holds accounts, so keep it to yourself |
| `make backup-atlas` | The same for the databases in Atlas that `.env` names |
| `make lint`, `make test`, `make test s=codedex-auth-service` | All repositories, or one. The tests get their own empty databases |
| `make test-all`, `make test-e2e` | Tests the running system. Not both at the same time |

What they stand for, and what is rare or deletes something:

| Command | What it does |
|---|---|
| `docker compose up --build --detach` | Starts everything, with the newest code of the folders |
| `docker compose ps` | What runs, and whether it is healthy |
| `docker compose logs --follow submission evaluator` | Logs of some services |
| `docker compose restart problem` | Restarts one service |
| `docker compose up --build --detach problem` | Builds and starts one service again |
| `docker compose stop` | Stops everything. The data stays |
| `docker compose down` | Also removes the containers. The data stays |
| `docker compose down --volumes` | **Also deletes all data** |
| `docker compose exec auth node dist/cli.js roles EMAIL super-admin` | Gives a user a role |
| `docker compose exec mongo mongosh codedex_problems` | Opens a database |
| `docker compose exec redis redis-cli` | Opens Redis |
| `docker compose run --rm seed` | Adds missing sample problems |
| `./scripts/test.sh` | Tests the running system. With `all`, it also judges every reference solution, which takes half an hour more |

## Logs

Every service writes one JSON object per line, with the same fields: `level`, `time`, `service`, `requestId`, `msg`, and for requests the method, path, status and duration. The gateway does the same.

The gateway gives each request an id and returns it as `X-Request-ID`. It travels through all calls and queues, so this shows everything that happened to one submission:

```bash
docker compose logs --no-log-prefix | grep REQUEST_ID
```

Only errors:

```bash
docker compose logs --no-log-prefix | grep -E '"level":"(error|fatal)"'
```

Passwords, tokens, code and the query of an address are not logged. Each line also goes through a filter that replaces them with `[hidden]`, if an error has one in its text. `make secrets` looks for passwords and keys in everything that git tracks and only says where they are, also in the full test on GitHub, where the keys of a run are shown as `***`. The values in `.env` are never printed: to see which are set, run `cut -d= -f1 .env`. Docker keeps at most 30 MB per container. `LOG_LEVEL=debug` shows more when a service runs outside of Docker. There is no central place to search logs, and there are no metrics yet.

## Tests

- `./scripts/test.sh` tests the running system: the gateway, an account from the email to logging out, every role on every protected endpoint, 137 programs with known verdicts, Run, every 20th reference solution of the sample problems (with `all`, every one, as GitHub does once a week, and as you should after a change to the evaluator or the problems), and a submission during which it kills the evaluator. With `AI_MOCK=true`, it also asks for AI feedback, talks to the interviewer, gets a draft and tests, checks that similar problems are found by their text, and stops the AI service to see that judging goes on. If it fails on GitHub, its last lines are also on the page of the run, where no login is needed.
- `npm run test:e2e` in CodeDexFrontend uses the running system like a person: it signs up, gets a wrong answer, submits again and solves the problem. It also writes a problem, publishes it as an admin, solves it and looks for all of that in the audit log. It bookmarks, annotates and lists problems, writes posts and comments, and hides a reported one, too. It gets notifications live and by email. It plays a whole contest with a copied solution, from the draft to the ratings and a virtual contest. It solves a problem about machine learning in PyTorch. It writes a page, with and without React, and one with a loop that never ends. It does an SQL interview, buys premium with a test payment, and writes a solution with two users at once. It designs a system with a drawing, and does an interview about one. With `AI_MOCK=true`, it asks for hints, an explanation and a review, talks to the interviewer, and turns a draft into a problem that is ready to publish. That turns on maintenance for a moment, so don't run it at the same time as `test.sh`, or right before it.
- `test.sh` creates an account, and only 20 an hour are allowed from one address. The browser tests forget that count, and make their accounts without the gateway, so they don't wait for it. One test signs up on the pages, like a user.
- Every service has a linter and unit tests: `make lint` and `make test` run them all. The frontend has only the linter, the browser tests, and `npm run check:pages`: in Chrome, every solution of a problem about a page has to pass its tests, and every typical mistake has to fail. `npm run check:projects` in the evaluator does the same for projects in the sandbox.

## Working on a service

1. Start everything, then stop the one you are working on, such as `docker compose stop problem`.
2. You need Node.js 24. In its folder, run `npm install`, copy `.env.example` to `.env` and fill it in. `INTERNAL_API_KEY` and `AUTH_SECRET` are the ones in this folder's `.env`. From outside the containers, MongoDB is on port 27018 and Redis on 6380.
3. Start it with `npm run dev` (problem service and frontend) or `npm start` (the others).

Containers can't reach a service that runs outside of them, so to work on the problem service, run the submission service and the evaluator outside as well. For the socket service, run the submission service outside.

## How it works

### How a submission is judged

1. The browser posts the code to the submission service, which fetches the driver code over REST, saves the submission as `PENDING` and adds a job to `SubmissionQueue` (BullMQ).
2. The evaluator fetches the tests, unless it has that version already. It starts a container, compiles the code once and runs it on each test case until one fails.
3. While it works, it publishes progress to the Redis pub/sub channel `submission:progress`. The socket service forwards it to the user.
4. The verdict goes into `EvaluationQueue`. The submission service saves it, then asks the socket service to push it to the user.

**Run** works in the same way with `RunQueue`, but only on the sample tests or the user's own input. Its result goes straight to the browser over pub/sub, and nothing is saved.

**Projects** in the sandbox use `ProjectRunQueue`. The job has no files: the evaluator fetches those that the user has saved, with the tests, from the problem service, runs each test in a new copy of the folder, and tells the problem service what has passed.

If the evaluator crashes, its jobs start again. If a job gets lost, the submission service queues it again. The first verdict of a submission is final, so doing work twice does no harm.

Progress uses pub/sub because losing an update doesn't matter. Submissions and verdicts use queues because they have to survive a restart.

Every request gets an id at the gateway. It travels along with the submission, and every service logs it as `requestId`, so one submission can be followed through all of them.

### Who may do what

The auth service signs an access token that lists the user's permissions, for 15 minutes. Every service checks it with the public key, so getting past the gateway doesn't help anyone. If a token has to be refused earlier, such as after a suspension, the auth service writes that to Redis, where the others look.

Services call each other with tokens of their own, which last a minute and work for one service. The gateway doesn't route those addresses.

### How a problem is published

1. In the admin panel, a problem setter writes the statement, the code around a solution, a reference solution and the tests. Each change makes a new version.
2. The evaluator runs the reference solution on all tests. If it passes in every language, the setter asks for a review.
3. An admin publishes that version. Until then, users see the one before.

Every change by an admin or setter is written to the audit log before it happens. If it can't be written, nothing is changed.

### Practicing

Accepted submissions make streaks and badges, visits, daily problems and contests give coins for the store, and submissions show how their time and memory compare with others. Everyone gets the same problem of the day. Days begin at midnight in India (IST) for everyone: for this problem, visits, coins, streaks and the number of AI requests. Problems can be bookmarked, annotated and collected in lists, which become study plans with sections. Once the problems of LeetCode are imported, there are its own plans, and those of NeetCode and Striver (TUF), too. Below each problem are similar ones, and after solving it, those to try next. The AI service helps to find them by comparing the statements. Without it, they are those with the same tags.

### Contests

1. A problem is reserved instead of published, so that nobody knows it. It gets its number when the contest is over. An admin puts it into a contest with a start, a length and points.
2. Users register, and solve the problems when the contest starts. The standings change with every verdict, and can be frozen for the last minutes.
3. After the end, the problems become public and all solutions are compared with each other. An admin looks at pairs that are alike, and can disqualify users.
4. The admin updates the ratings. From then on, anyone can do the contest again as a virtual one, against the standings of that time.

### Practice interviews

A user chooses a time and how many problems, and gets random ones they haven't solved, without hints or editorials. After the end, a score says how it went. The submission service has the clock, and the problem service chooses the problems.

An interview about system design has one question. Sending the answer ends it, and then the model answer and a checklist are there instead of a score.

Interviews can also be about the user, with questions to answer in writing, or about pages for the browser.

### Interview loops

`/loops` has all rounds of an interview, for a role or a company: for example a test, code, design and a talk. Rounds come in order, but each can be on another day, or be skipped. At the end, a report says how each round went, which one to work on first, and with which study plan.

What companies ask isn't public, so their loops come from reports of candidates. Each page links its sources and says when they were read. One loop in 30 days is free, those of companies need premium.

### Questions and timed tests

1. Not every problem is code. A question has options, a number or a written answer, and otherwise all that problems have: lists, notes, comments, search and versions.
2. The browser gets the options in an order of its own for each user, and never what is right. The submission service takes the answer, and asks the problem service whether it is right.
3. A right answer shows the explanation. After a wrong one, the user can try again or have the right one shown. Then a right answer counts from the next day on.
4. For a written answer, the user sees a model answer and ticks what theirs had. It counts as done, not as solved, because nobody checked it. No answer brings coins.
5. A design has seven steps, such as the API and the data. Its estimates are checked as numbers, and the rest is compared like a written answer. The drawing is made on a board of [Excalidraw](https://github.com/excalidraw/excalidraw) and saved with the answer.

There are 1,615 to start with: aptitude, logic, data interpretation, language, operating systems, networks, databases, object-oriented programming, data engineering, data analysis, AI engineering, backend engineering, frontend engineering, ML engineering, work at customers, mobile development, software engineering, and what a piece of code prints. 155 of them are made by programs, with other numbers for each user and day, so an answer can't be passed on, and practice never runs out. A question can have a chart, which can also be read as a table. The code in questions was run to be sure of what it prints. Six free collections helped: `scripts/questions/LICENSES.md` in the problem service names them, and those that only showed which topics engineers are asked about.

Another 30 are about the design of systems. Many were adapted from two free collections, which are named below each answer. [How they are made](https://github.com/vdroid1331/code-dex-problem-service/blob/main/scripts/systems/README.md).

And 74 are about behavior, as in a talk with HR. The texts are our own, and the people in them are made up. Four free collections showed which questions are common. [How they are made](https://github.com/vdroid1331/code-dex-problem-service/blob/main/scripts/hr/README.md).

Users can write down their own stories once, at `/stories`, and link them to the questions they answer. Nobody else can read them, also no admin. The AI only gets a story or an answer if its owner asks for feedback, and the page says where it goes.

A timed test has up to 50 questions of a topic, or those of a list, one clock, and marks that can be negative. The answers are saved while it runs. What was right, and why, is only shown at the end.

### AI feedback

1. A user asks why their code failed, for hints or for a review of accepted code. The AI service gets the code from the submission service, and the public part of the problem from the problem service.
2. If the same question was asked before, the saved answer is used. Otherwise it goes into `AIQueue`, because the free limits of the models are small.
3. A Gemini model answers. If its limit is used up, a second one does. The answer goes to the browser over the Redis pub/sub channel `ai:result`.

Tests alone decide about code, and the AI service can't change a verdict. Nothing waits for it. It never sees hidden tests, and gives no help in a contest or an interview. In a practice interview, it can play the interviewer, who asks questions but gives nothing away. About system design, it gets what was written, and the names and arrows of the drawing as text.

In the admin panel, it also suggests tests, drafts problems and compares solutions that look alike. The expected outputs of tests always come from a reference solution that the evaluator runs, a draft needs accepted solutions and a person to be published, and only a person decides about a match.

It is off until `.env` has a `GEMINI_API_KEY`, which is free. The [README of the AI service](https://github.com/vdroid1331/codedex-ai-service) explains how to get one, and what Google does with the code. With `AI_MOCK=true`, the answers are made up.

### Coding together

1. A user opens a room for a problem and sends the link to others.
2. All write in the same editor. Each change goes through the socket service to the others, as an update of a Yjs document. Changes made at the same time merge to the same text everywhere.
3. Redis keeps the document for 24 hours after the last change, so neither a restart nor a lost connection loses anything.

### SQL problems

A solution is a query for PostgreSQL or MySQL, or a function in Python that uses Pandas. The evaluator starts a database in the sandbox of each submission, or reads the tables into DataFrames, and compares what the solution finds with the expected rows.

20 of them are for data engineers and data analysts. In Pandas, `import duckdb` works as well. [How they are made](https://github.com/vdroid1331/code-dex-problem-service/blob/main/scripts/tables/README.md).

### Problems about servers

A solution is a function `handle(request)` in JavaScript, TypeScript or Python. The code after it starts a real HTTP server on `127.0.0.1` in the sandbox, which has no other network, and sends the requests of the test to it: one by one, or at the same time. A test can also move the clock, look into the SQLite database, and count how often another service was asked. So rate limits, tokens that end, lost updates and payments that come twice are all tested for real. [How they are made](https://github.com/vdroid1331/code-dex-problem-service/blob/main/scripts/backend/README.md).

### Problems about pages

A solution is HTML, CSS and JavaScript, or a React component. Here, the evaluator has nothing to do: the tests run in the user's own browser, and one can see them click. The frame they run in can't read the page around it, its cookies or its storage, and has no network. It gets React and the compiled JSX from CodeDex.

Our server only hears which tests have passed, so somebody could cheat. These problems are for practice: they bring no coins, and aren't in contests, interviews or timed tests. Some were adapted from a free collection. [How they are made](https://github.com/vdroid1331/code-dex-problem-service/blob/main/scripts/frontend/README.md).

### Problems about files

A solution is a script in Bash. The evaluator saves the input of a test as a file, such as `words.txt`, and compares what the script prints.

### Problems about machine learning

A solution is a function in Python with NumPy, or in PyTorch. The input of a test is JSON, which the code around the solution turns into arrays or tensors, and the answers are compared as numbers with a tolerance. [How they are made](https://github.com/vdroid1331/code-dex-problem-service/blob/main/scripts/ml/README.md).

Problems for AI engineers work the same: cut texts, search, call tools, run an agent, count the cost. Where one needs a language model, it gets a fake one, whose replies are part of the test. So they need no key, cost nothing, and have the same verdict each time.

### Problems about design

A solution is a class, and the input of a test has the calls of its methods, one per line. The code around the solution makes the object, calls them, and prints what they return. Which classes somebody chose can't be tested, so a checklist and a class diagram are below the editorial. [How they are made](https://github.com/vdroid1331/code-dex-problem-service/blob/main/scripts/design/README.md).

### Premium

1. The auth service makes an order, and sends the user to the page of the payment provider.
2. The provider tells the auth service with a signed webhook how the payment went. Only that counts, and not that the user came back.
3. The next access token has the permission `premium:use`: for companies of problems, interviews of a company, and as many interviews as the user likes.

Users can also swap coins for a month of premium, or for a day that is missing in their streak. Nobody can buy coins.

`mock-payments` plays the part of the provider. **No money moves**: whoever opens a payment decides how it ends. It must never be used for a real site. A real provider needs one more implementation of `PaymentProvider` in the auth service.

### Discussing

Users write about interviews, offers, careers and studying, ask questions, and share solutions once theirs was accepted. Posts about interviews and offers name the company, the role and what was asked or paid, can be found by company, and can be written without a name. Each problem also has its own comments. Others vote, comment, reply and report. Moderators see the reports in the admin panel, where they can hide something, warn its author or suspend them.

### Notifications

1. Something happens: a comment, a reply, a decision of a moderator, a contest that starts soon, an announcement or a new rating. The service where it happens adds a job to `NotificationQueue`, and doesn't wait for it.
2. The auth service saves the notification for each user who wants it. A job that runs again tells nobody twice.
3. It publishes it to the Redis pub/sub channel `notification:new`. The socket service forwards it to all open tabs of the user.
4. Users who asked for emails in the settings get one, too. A failed one is tried again.

## Deploying it for free

CodeDex isn't deployed anywhere. This is a plan for later, which nobody has tried yet. Providers change what is free, so look at their pages first.

**It needs a real virtual machine**, because the evaluator starts Docker containers. App platforms such as Render don't allow that, and [Render's free services also block the ports for sending email](https://render.com/docs/outbound-connections).

| What | Where | Free |
|---|---|---|
| Machine | [Oracle Cloud Always Free](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm), Ampere A1 | 2 CPUs, 12 GB of memory, 200 GB of disk. Machines that do nothing can be taken away. All images also run on ARM |
| Smaller machine | [Google Cloud e2-micro](https://cloud.google.com/free/docs/free-cloud-features) | 1 GB of memory: too little for all of CodeDex |
| Database | The MongoDB in Docker, or [Atlas](https://www.mongodb.com/docs/atlas/reference/free-shared-limitations/) | 0.5 GB |
| Email | [Brevo](https://www.brevo.com/free-smtp-server) | 300 a day |
| Email | [Gmail](https://support.google.com/a/answer/176600) with an [app password](https://support.google.com/accounts/answer/185833) | For yourself and a few testers |
| Address and HTTPS | [DuckDNS](https://www.duckdns.org) with [Caddy](https://caddyserver.com/docs/automatic-https), or a [Cloudflare Tunnel](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/) | Yes |

**Email from a machine:** [Oracle blocks port 25](https://docs.oracle.com/en-us/iaas/releasenotes/changes/f7e95770-9844-43db-916c-6ccbaf2cfe24/index.htm) for new accounts, and [Google does, too, but allows 587 and 465](https://cloud.google.com/compute/docs/tutorials/sending-mail). Use port 587 with one of the providers above.

1. Make an Ubuntu machine (ARM, 2 CPUs, 12 GB). Open only the ports 22, 80 and 443, in the network rules of Oracle **and** in the firewall of the machine.
2. Install [Docker](https://docs.docker.com/engine/install/ubuntu/), clone this repository and run `./scripts/setup.sh`.
3. Point a name to the machine, such as `codedex.duckdns.org`.
4. Set in `.env`:

   ```bash
   PUBLIC_URL=https://codedex.duckdns.org
   SMTP_URL='smtp://LOGIN:SMTP_KEY@smtp-relay.brevo.com:587'
   MAIL_FROM='CodeDex <you@example.com>'
   ```

5. Install [Caddy](https://caddyserver.com/docs/install) on the machine. This is all of its `/etc/caddy/Caddyfile`:

   ```
   codedex.duckdns.org {
       reverse_proxy 127.0.0.1:8080
   }
   ```

6. Run `docker compose up --build --detach`, make an account and give yourself the role `super-admin`.

**Before others may use it:**

- Behind Caddy, the gateway sees one address for all visitors, so its limits count them together. Tell Nginx to trust Caddy with [`set_real_ip_from` and `real_ip_header`](https://nginx.org/en/docs/http/ngx_http_realip_module.html).
- Turn off the test payments: empty `PAYMENT_KEY` and `PAYMENT_WEBHOOK_SECRET`. Anyone could get premium for nothing. `setup.sh` fills them in again, so don't run it afterwards without looking.
- Don't import the problems of LeetCode. Write your own.
- The evaluator can control Docker, which is as good as root on its machine. Give it a machine of its own.
- Make backups, and try to restore one.

## When something goes wrong

| What you see | What to do |
|---|---|
| `port is already allocated` | Change that port in `.env` |
| A service is `unhealthy` | `docker compose logs SERVICE`, and open its `/health` |
| `Run scripts/setup.sh first` | `.env` is missing or has no keys: run `./scripts/setup.sh` |
| The first submission waits for minutes | Its compiler image is being built: `docker compose logs --follow evaluator` |
| The app looks old after an update | `docker compose up --build --detach`, then reload the page |
| No email arrives | They are at http://localhost:8025, unless `SMTP_URL` is set |
| No admin panel | Turn on two-factor login, give yourself the role, log in again |
| Atlas: `Could not connect to any servers` | Your address isn't allowed under **Network Access** |
| Atlas: `bad auth` | Wrong password, or special characters that aren't URL-encoded |
| Problems are missing after seeding | They went into another database: compare `--dry-run` with `PROBLEM_DB_URL` |
| `Too many requests` when signing up | Only 20 accounts an hour from one address |
| Not enough disk space | `docker image prune` removes old images without a name |
