# CodeDex

An online judge: submit code in C, C++, Go, Java, Python, JavaScript, TypeScript, SQL (PostgreSQL and MySQL) or Pandas, watch it being judged live, and get a verdict.

Each service has its own repository. This one explains how they fit together and how to run them.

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

## How a submission is judged

1. The browser posts the code to the submission service, which fetches the driver code over REST, saves the submission as `PENDING` and adds a job to `SubmissionQueue` (BullMQ).
2. The evaluator fetches the tests, unless it has that version already. It starts a container, compiles the code once and runs it on each test case until one fails.
3. While it works, it publishes progress to the Redis pub/sub channel `submission:progress`. The socket service forwards it to the user.
4. The verdict goes into `EvaluationQueue`. The submission service saves it, then asks the socket service to push it to the user.

**Run** works in the same way with `RunQueue`, but only on the sample tests or the user's own input. Its result goes straight to the browser over pub/sub, and nothing is saved.

If the evaluator crashes, its jobs start again. If a job gets lost, the submission service queues it again. The first verdict of a submission is final, so doing work twice does no harm.

Progress uses pub/sub because losing an update doesn't matter. Submissions and verdicts use queues because they have to survive a restart.

Every request gets an id at the gateway. It travels along with the submission, and every service logs it as `requestId`, so one submission can be followed through all of them.

## Who may do what

The auth service signs an access token that lists the user's permissions, for 15 minutes. Every service checks it with the public key, so getting past the gateway doesn't help anyone. If a token has to be refused earlier, such as after a suspension, the auth service writes that to Redis, where the others look.

Services call each other with tokens of their own, which last a minute and work for one service. The gateway doesn't route those addresses.

## How a problem is published

1. In the admin panel, a problem setter writes the statement, the code around a solution, a reference solution and the tests. Each change makes a new version.
2. The evaluator runs the reference solution on all tests. If it passes in every language, the setter asks for a review.
3. An admin publishes that version. Until then, users see the one before.

Every change by an admin or setter is written to the audit log before it happens. If it can't be written, nothing is changed.

## Practicing

Accepted submissions make streaks and badges, visits, daily problems and contests give coins for the store, and submissions show how their time and memory compare with others. Everyone gets the same problem of the day. Problems can be bookmarked, annotated and collected in lists, which become study plans with sections. Once the problems of LeetCode are imported, there are its own plans, and those of NeetCode and Striver (TUF), too. Below each problem are similar ones, and after solving it, those to try next. The AI service helps to find them by comparing the statements. Without it, they are those with the same tags.

## Contests

1. A problem is reserved instead of published, so that nobody knows it. An admin puts it into a contest with a start, a length and points.
2. Users register, and solve the problems when the contest starts. The standings change with every verdict, and can be frozen for the last minutes.
3. After the end, the problems become public and all solutions are compared with each other. An admin looks at pairs that are alike, and can disqualify users.
4. The admin updates the ratings. From then on, anyone can do the contest again as a virtual one, against the standings of that time.

## Practice interviews

A user chooses a time and how many problems, and gets random ones they haven't solved, without hints or editorials. After the end, a score says how it went. The submission service has the clock, and the problem service chooses the problems.

## AI feedback

1. A user asks why their code failed, for hints or for a review of accepted code. The AI service gets the code from the submission service, and the public part of the problem from the problem service.
2. If the same question was asked before, the saved answer is used. Otherwise it goes into `AIQueue`, because the free limits of the models are small.
3. A Gemini model answers. If its limit is used up, a second one does. The answer goes to the browser over the Redis pub/sub channel `ai:result`.

Tests alone decide about code, and the AI service can't change a verdict. Nothing waits for it. It never sees hidden tests, and gives no help in a contest or an interview. In a practice interview, it can play the interviewer, who asks questions but gives nothing away.

In the admin panel, it also suggests tests, drafts problems and compares solutions that look alike. The expected outputs of tests always come from a reference solution that the evaluator runs, a draft needs accepted solutions and a person to be published, and only a person decides about a match.

It is off until `.env` has a `GEMINI_API_KEY`, which is free. The [README of the AI service](https://github.com/vdroid1331/codedex-ai-service) explains how to get one, and what Google does with the code. With `AI_MOCK=true`, the answers are made up.

## Coding together

1. A user opens a room for a problem and sends the link to others.
2. All write in the same editor. Each change goes through the socket service to the others, as an update of a Yjs document. Changes made at the same time merge to the same text everywhere.
3. Redis keeps the document for 24 hours after the last change, so neither a restart nor a lost connection loses anything.

## SQL problems

A solution is a query for PostgreSQL or MySQL, or a function in Python that uses Pandas. The evaluator starts a database in the sandbox of each submission, or reads the tables into DataFrames, and compares what the solution finds with the expected rows.

## Premium

1. The auth service makes an order, and sends the user to the page of the payment provider.
2. The provider tells the auth service with a signed webhook how the payment went. Only that counts, and not that the user came back.
3. The next access token has the permission `premium:use`: for companies of problems, interviews of a company, and as many interviews as the user likes.

Users can also swap coins for a month of premium, or for a day that is missing in their streak. Nobody can buy coins.

`mock-payments` plays the part of the provider. **No money moves**: whoever opens a payment decides how it ends. It must never be used for a real site. A real provider needs one more implementation of `PaymentProvider` in the auth service.

## Discussing

Users write about interviews, offers, careers and studying, ask questions, and share solutions once theirs was accepted. Posts about interviews and offers name the company, the role and what was asked or paid, can be found by company, and can be written without a name. Each problem also has its own comments. Others vote, comment, reply and report. Moderators see the reports in the admin panel, where they can hide something, warn its author or suspend them.

## Notifications

1. Something happens: a comment, a reply, a decision of a moderator, a contest that starts soon, an announcement or a new rating. The service where it happens adds a job to `NotificationQueue`, and doesn't wait for it.
2. The auth service saves the notification for each user who wants it. A job that runs again tells nobody twice.
3. It publishes it to the Redis pub/sub channel `notification:new`. The socket service forwards it to all open tabs of the user.
4. Users who asked for emails in the settings get one, too. A failed one is tried again.

## Running it

You need Docker, Git and OpenSSL.

```bash
git clone https://github.com/vdroid1331/codedex-infra.git
cd codedex-infra
./scripts/setup.sh
docker compose up --build
```

Then open http://localhost:8080. `setup.sh` clones the other repositories next to this one and makes a `.env` with new keys. After an update, run it again: it adds what is new and changes nothing else. The first start adds 38 sample problems, 25 of them about databases, and two study plans, and downloads about 3 GB of compiler images in the background: the first submission in each language waits for its image.

If an admin has changed any setting before an update that brings new languages, those stay off until they are turned on at http://localhost:8080/admin/judge. Sample problems get the new languages by themselves, unless somebody changed them.

To run or submit code, create an account. The email with the link doesn't leave your computer: open it at http://localhost:8025. This makes you an admin, once you turn on two-factor login in the settings:

```bash
docker compose exec auth node dist/cli.js roles you@example.com super-admin
```

If a port is taken, change it in `.env`. All ports are only open to your own computer.

| Address | What |
|---|---|
| http://localhost:8080 | The app, through the gateway |
| http://localhost:8025 | Emails |
| http://localhost:8026 | Test payments, where they can be refunded |
| http://localhost:8080/admin | The admin panel, for those who may use it |
| http://localhost:3000/health to 3005 | What each service depends on, and whether it works |

### Working on a service

1. Start everything, then stop the one you are working on, such as `docker compose stop problem`.
2. You need Node.js 24. In its folder, run `npm install`, copy `.env.example` to `.env` and fill it in. `INTERNAL_API_KEY` and `AUTH_SECRET` are the ones in this folder's `.env`. From outside the containers, MongoDB is on port 27018 and Redis on 6380.
3. Start it with `npm run dev` (problem service and frontend) or `npm start` (the others).

Containers can't reach a service that runs outside of them, so to work on the problem service, run the submission service and the evaluator outside as well. For the socket service, run the submission service outside.

## Tests

- `./scripts/test.sh` tests the running system: the gateway, an account from the email to logging out, every role on every protected endpoint, 107 programs with known verdicts, Run, the reference solutions of all sample problems in every language, and a submission during which it kills the evaluator. With `AI_MOCK=true`, it also asks for AI feedback, talks to the interviewer, gets a draft and tests, checks that similar problems are found by their text, and stops the AI service to see that judging goes on.
- `npm run test:e2e` in CodeDexFrontend uses the running system like a person: it signs up, gets a wrong answer, submits again and solves the problem. It also writes a problem, publishes it as an admin, solves it and looks for all of that in the audit log. It bookmarks, annotates and lists problems, writes posts and comments, and hides a reported one, too. It gets notifications live and by email. It plays a whole contest with a copied solution, from the draft to the ratings and a virtual contest. It does an SQL interview, buys premium with a test payment, and writes a solution with two users at once. With `AI_MOCK=true`, it asks for hints, an explanation and a review, talks to the interviewer, and turns a draft into a problem that is ready to publish. That turns on maintenance for a moment, so don't run it at the same time as `test.sh`.
- Both of these create accounts, and only 20 an hour are allowed from one address. Together they need 16, so the second time within an hour can fail.
- Every repository has a linter: `npm run lint`. All but the frontend also have unit tests: `npm test`.
