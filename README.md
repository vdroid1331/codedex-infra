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
| [codedex-shared](https://github.com/vdroid1331/codedex-shared) | Message formats and server code that the services share | |
| codedex-infra | This repository: Docker Compose, the Nginx gateway and the full test | 8080 |

## How a submission is judged

1. The browser posts the code to the submission service, which fetches the driver code over REST, saves the submission as `PENDING` and adds a job to `SubmissionQueue` (BullMQ).
2. The evaluator fetches the tests, unless it has that version already. It starts a container, compiles the code once and runs it on each test case until one fails.
3. While it works, it publishes progress to the Redis pub/sub channel `submission:progress`. The socket service forwards it to the user.
4. The verdict goes into `EvaluationQueue`. The submission service saves it, then asks the socket service to push it to the user.

**Run** works in the same way with `RunQueue`, but only on the sample tests or the user's own input. Its result goes straight to the browser over pub/sub, and nothing is saved.

If the evaluator crashes, its jobs start again. If a job gets lost, the submission service queues it again. The first verdict of a submission is final, so doing work twice does no harm.

Progress uses pub/sub because losing an update doesn't matter. Submissions and verdicts use queues because they have to survive a restart.

Every request gets an id at the gateway. It travels along with the submission, and every service logs it as `requestId`, so one submission can be followed through all of them.

## Running it

You need Docker, Git and OpenSSL.

```bash
git clone https://github.com/vdroid1331/codedex-infra.git
cd codedex-infra
./scripts/setup.sh
docker compose up --build
```

Then open http://localhost:8080. `setup.sh` clones the other repositories next to this one and makes a `.env` with a new key. The first start adds 13 sample problems, and downloads about 3 GB of compiler images in the background: the first submission in each language waits for its image.

If a port is taken, change it in `.env`. All ports are only open to your own computer.

| Address | What |
|---|---|
| http://localhost:8080 | The app, through the gateway |
| http://localhost:3002/ui | Queue dashboard |
| http://localhost:3000/health to 3003 | What each service depends on, and whether it works |

### Working on a service

1. Start everything, then stop the one you are working on, such as `docker compose stop problem`.
2. You need Node.js 24. In its folder, run `npm install`, copy `.env.example` to `.env` and fill it in. `INTERNAL_API_KEY` is the one in this folder's `.env`. From outside the containers, MongoDB is on port 27018 and Redis on 6380.
3. Start it with `npm run dev` (problem service and frontend) or `npm start` (the others).

Containers can't reach a service that runs outside of them, so to work on the problem service, run the submission service and the evaluator outside as well. For the socket service, run the submission service outside.

## Tests

- `./scripts/test.sh` tests the running system: the gateway, 29 programs with known verdicts, Run, the reference solutions of all sample problems in every language, and a submission during which it kills the evaluator.
- Every repository has a linter: `npm run lint`. The problem, submission and evaluator services and codedex-shared also have unit tests: `npm test`.
