# CodeDex

An online judge: submit code in C++, Java or Python, watch it being judged live, and get a verdict.

Each service has its own repository. This one explains how they fit together and how to run them.

| Repository | What it does | Port |
|---|---|---|
| [code-dex-problem-service](https://github.com/vdroid1331/code-dex-problem-service) | Problems and their test cases (Express, MongoDB) | 3000 |
| [codedex-submission-service](https://github.com/vdroid1331/codedex-submission-service) | Accepts submissions, saves verdicts (Fastify, MongoDB) | 3001 |
| [code-dex-evaluator-service](https://github.com/vdroid1331/code-dex-evaluator-service) | Runs code in Docker containers (TypeScript, Express) | 3002 |
| [codedex-socket-server](https://github.com/vdroid1331/codedex-socket-server) | Pushes progress and verdicts to the browser (Socket.io) | 3003 |
| [CodeDexFrontend](https://github.com/vdroid1331/CodeDexFrontend) | React app | 5173 |

## How a submission is judged

1. The browser posts the code to the submission service, which fetches the problem over REST, saves the submission as `PENDING` and adds a job to `SubmissionQueue` (BullMQ).
2. The evaluator starts a container, compiles the code once and runs it on each test case until one fails.
3. While it works, it publishes progress to the Redis pub/sub channel `submission:progress`. The socket service forwards it to the user.
4. The verdict goes into `EvaluationQueue`. The submission service saves it, then asks the socket service to push it to the user.

Progress uses pub/sub because losing an update doesn't matter. Submissions and verdicts use queues because they have to survive a restart.

## Running it

You need Node.js 22 or later, Docker, Redis and MongoDB.

1. Clone the repositories next to each other. The current code is on the `phase-0a-judge` branch:

```bash
git clone -b phase-0a-judge https://github.com/vdroid1331/code-dex-problem-service.git
git clone -b phase-0a-judge https://github.com/vdroid1331/codedex-submission-service.git
git clone -b phase-0a-judge https://github.com/vdroid1331/code-dex-evaluator-service.git
git clone -b phase-0a-judge https://github.com/vdroid1331/codedex-socket-server.git codedex-socket-service
git clone -b phase-0a-judge https://github.com/vdroid1331/CodeDexFrontend.git
```

2. In each folder, copy `.env.example` to `.env` and fill it in. `INTERNAL_API_KEY` must be the same in the problem, submission and socket services.
3. Run `npm install` in each folder.
4. Add the sample problem: `npm run seed` in `code-dex-problem-service`.
5. Start Redis, MongoDB and Docker, then each service:

| Folder | Command |
|---|---|
| `code-dex-problem-service` | `npm run dev` |
| `codedex-submission-service` | `npm start` |
| `code-dex-evaluator-service` | `npm start` |
| `codedex-socket-service` | `npm start` |
| `CodeDexFrontend` | `npm run dev` |

The evaluator downloads about 3 GB of compiler images the first time.

## Tests

- `npm test` in `code-dex-evaluator-service`: output checker, compiler messages and Docker stream decoder
- `npm test` in `code-dex-problem-service`: Markdown sanitizer, problem filters and import scripts
- `npm run verdicts` in `codedex-submission-service`: submits 26 programs with known verdicts through the API. Everything has to be running.
