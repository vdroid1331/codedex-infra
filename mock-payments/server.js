// Plays the part of a payment provider, as Mailpit does for emails. No money moves, and it never
// asks for a card. Whoever opens a payment decides how it ends, so never use it for a real site.
import { createHmac, randomUUID, timingSafeEqual } from 'node:crypto';
import { createServer } from 'node:http';

const PAGE = 20;
const MAX_PAYMENTS = 1000;
const MAX_BODY = 10_000;
const RETRY_MS = [1, 2, 5, 15, 60, 300].map(seconds => seconds * 1000);

const escape = text => String(text).replace(/[&<>"']/g, character => `&#${character.charCodeAt(0)};`);
const price = ({ amount, currency }) => new Intl.NumberFormat('en-IN', { style: 'currency', currency }).format(amount / 100);

const page = (title, body) => `<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>${title}</title><style>
:root { color-scheme: light dark } body { font: 16px/1.5 system-ui, sans-serif; max-width: 46rem; margin: 3rem auto; padding: 0 1rem }
main.card { max-width: 24rem; margin: auto; border: 1px solid #8886; border-radius: 12px; padding: 1.5rem }
.test { background: #fc06; border-radius: 6px; padding: .25rem .75rem; font-size: .875rem } .price { font-size: 2rem; font-weight: 600; margin: 0 }
button { font: inherit; padding: .5rem 1rem; border-radius: 8px; border: 1px solid #8888; background: none; cursor: pointer }
.card button { width: 100%; margin-top: .5rem } button.main { background: #1a7f4b; border-color: #1a7f4b; color: #fff }
table { width: 100%; border-collapse: collapse } td, th { text-align: left; padding: .5rem; border-bottom: 1px solid #8884 }
</style>${body}</html>`;

/** `publicUrl` is where the browser reaches this server, and `webhookUrl` where news go to. */
export function createMockPayments({ key, webhookSecret, webhookUrl, publicUrl, retries = RETRY_MS }) {
    /** Only in memory: after a restart, they are gone */
    const payments = new Map();

    async function deliver(event) {
        const body = JSON.stringify(event);
        for(const wait of [...retries, null]) {
            const timestamp = String(Math.floor(Date.now() / 1000));
            const signature = createHmac('sha256', webhookSecret).update(`${timestamp}.${body}`).digest('hex');
            try {
                const response = await fetch(webhookUrl, {
                    method: 'POST', body, signal: AbortSignal.timeout(10_000),
                    headers: { 'content-type': 'application/json', 'x-payment-timestamp': timestamp, 'x-payment-signature': signature }
                });
                if(response.ok) return;
                console.log(`${event.orderId} ${event.status}: the webhook answered ${response.status}`);
            } catch(error) {
                console.log(`${event.orderId} ${event.status}: ${error.message}`);
            }
            if(wait === null) console.log(`${event.orderId} ${event.status}: given up`);
            else await new Promise(resolve => setTimeout(resolve, wait).unref());
        }
    }

    function change(payment, status) {
        payment.status = status;
        const { orderId, amount, currency } = payment;
        deliver({ orderId, status, amount, currency, at: new Date().toISOString() });
    }

    function create({ orderId, amount, currency, description, email, returnUrl }) {
        const texts = [orderId, currency, description, email, returnUrl];
        if(!texts.every(text => typeof text === 'string' && text.length < 1000) || !Number.isInteger(amount) || amount <= 0) return null;
        if(!/^https?:\/\//.test(returnUrl) || !/^[A-Z]{3}$/.test(currency)) return null;
        if(payments.size >= MAX_PAYMENTS) payments.delete(payments.keys().next().value);
        const id = randomUUID();
        payments.set(id, { id, orderId, amount, currency, description, email, returnUrl, status: 'open', createdAt: new Date() });
        return { id, url: `${publicUrl}/pay/${id}` };
    }

    const checkoutPage = payment => page('Test payment', `<main class="card"><p class="test">Test payment: no money moves</p>
<p>${escape(payment.description)}</p><p class="price">${escape(price(payment))}</p><p>${escape(payment.email)}</p>${payment.status === 'open' ? `
<form method="post"><button class="main" name="outcome" value="paid">Pay</button><button name="outcome" value="failed">Let the payment fail</button></form>`
        : `<p>This payment is ${payment.status}.</p>`}<p><a href="${escape(payment.returnUrl)}">Back to the shop</a></p></main>`);

    function listPage(number) {
        const all = [...payments.values()].reverse();
        const pages = Math.max(Math.ceil(all.length / PAGE), 1);
        const rows = all.slice((number - 1) * PAGE, number * PAGE).map(payment => `<tr><td>${payment.createdAt.toLocaleString('sv', { timeZone: 'Asia/Kolkata' }).slice(0, 16)}</td>
<td>${escape(payment.email)}</td><td>${escape(price(payment))}</td><td>${payment.status}</td><td>${payment.status === 'paid'
    ? `<form method="post" action="/payments/${payment.id}/refund"><button aria-label="Refund ${escape(payment.email)}">Refund</button></form>` : ''}</td></tr>`);
        const links = Array.from({ length: pages }, (_, i) => i + 1 === number ? `<b>${i + 1}</b>` : `<a href="/?page=${i + 1}">${i + 1}</a>`);
        return page('Test payments', `<h1>Test payments</h1>${rows.length ? `<table><tr><th>Time (IST)</th><th>Who</th><th>Amount</th><th>Status</th><th></th></tr>${rows.join('')}</table>
<p>${pages > 1 ? links.join(' ') : ''}</p>` : '<p>Nobody has bought anything yet.</p>'}`);
    }

    function hasKey(header = '') {
        const [given, expected] = [Buffer.from(header), Buffer.from(`Bearer ${key}`)];
        return given.length === expected.length && timingSafeEqual(given, expected);
    }

    async function readBody(request) {
        let body = '';
        for await (const chunk of request) {
            body += chunk;
            if(body.length > MAX_BODY) throw new Error('This is too long');
        }
        return body;
    }

    return createServer(async (request, response) => {
        const send = (status, body, headers = {}) => {
            const isJson = typeof body === 'object';
            response.writeHead(status, { 'content-type': isJson ? 'application/json' : 'text/html; charset=utf-8', ...headers });
            response.end(isJson ? JSON.stringify(body) : body);
        };
        const notFound = () => send(404, page('Not found', '<h1>There is no such payment</h1><p>Payments are forgotten when this server restarts.</p>'));
        try {
            const { pathname, searchParams } = new URL(request.url, 'http://localhost');
            const route = `${request.method} ${pathname}`;
            if(route === 'GET /health') return send(200, { status: 'ok' });
            if(route === 'GET /') return send(200, listPage(Math.max(Math.trunc(Number(searchParams.get('page'))) || 1, 1)));
            if(route === 'POST /v1/checkouts') {
                if(!hasKey(request.headers.authorization)) return send(401, { error: 'Wrong key' });
                const created = create(JSON.parse(await readBody(request)));
                return created ? send(201, created) : send(400, { error: 'Something is missing or wrong' });
            }

            const [, id] = pathname.match(/^\/pay\/([\w-]+)$/) ?? [];
            const payment = payments.get(id);
            if(id && !payment) return notFound();
            if(payment && request.method === 'GET') return send(200, checkoutPage(payment));
            if(payment && request.method === 'POST') {
                const outcome = new URLSearchParams(await readBody(request)).get('outcome');
                if(!['paid', 'failed'].includes(outcome)) return send(400, { error: 'The outcome is paid or failed' });
                if(payment.status === 'open') change(payment, outcome);
                return send(303, '', { location: payment.returnUrl });
            }

            const [, refunded] = route.match(/^POST \/payments\/([\w-]+)\/refund$/) ?? [];
            if(refunded) {
                const paid = payments.get(refunded);
                if(!paid) return notFound();
                if(paid.status === 'paid') change(paid, 'refunded');
                return send(303, '', { location: '/' });
            }
            return send(404, { error: 'Not found' });
        } catch(error) {
            return send(400, { error: error.message });
        }
    });
}

if(import.meta.main) {
    const { PORT = '8026', PAYMENT_KEY, PAYMENT_WEBHOOK_SECRET, WEBHOOK_URL, PUBLIC_URL } = process.env;
    if(!PAYMENT_KEY || !PAYMENT_WEBHOOK_SECRET) console.log('Without PAYMENT_KEY and PAYMENT_WEBHOOK_SECRET, nothing can be bought. Run scripts/setup.sh');
    createMockPayments({ key: PAYMENT_KEY || randomUUID(), webhookSecret: PAYMENT_WEBHOOK_SECRET || randomUUID(), webhookUrl: WEBHOOK_URL, publicUrl: PUBLIC_URL })
        .listen(Number(PORT), () => console.log(`Listening on port ${PORT}`));
}
