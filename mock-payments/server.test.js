import assert from 'node:assert';
import { createHmac } from 'node:crypto';
import { createServer } from 'node:http';
import test from 'node:test';

import { createMockPayments } from './server.js';

const listen = server => new Promise(resolve => server.listen(0, '127.0.0.1', () => resolve(`http://127.0.0.1:${server.address().port}`)));

test('a payment, from the checkout to the refund', async t => {
    const news = [];
    let failures = 1;
    const shop = createServer(async (request, response) => {
        let body = '';
        for await (const chunk of request) body += chunk;
        const { 'x-payment-timestamp': timestamp, 'x-payment-signature': signature } = request.headers;
        assert.strictEqual(signature, createHmac('sha256', 'secret').update(`${timestamp}.${body}`).digest('hex'));
        if(failures-- <= 0) news.push(JSON.parse(body));
        response.writeHead(failures < 0 ? 200 : 500).end();
    });
    const webhookUrl = await listen(shop);
    const payments = createMockPayments({ key: 'key', webhookSecret: 'secret', webhookUrl, publicUrl: 'http://pay.test', retries: [10, 10] });
    const url = await listen(payments);
    t.after(() => [shop, payments].forEach(server => (server.closeAllConnections(), server.close())));

    const checkout = { orderId: 'o1', amount: 49900, currency: 'INR', description: '<b>One month</b>', email: 'ann@example.com', returnUrl: 'http://shop.test/premium?order=o1' };
    const order = (body, key = 'key') => fetch(`${url}/v1/checkouts`, { method: 'POST', headers: { authorization: `Bearer ${key}` }, body: JSON.stringify(body) });
    const post = (path, body) => fetch(`${url}${path}`, { method: 'POST', body: new URLSearchParams(body), redirect: 'manual' });
    const arrived = async count => {
        for(let i = 0; i < 100 && news.length < count; i++) await new Promise(resolve => setTimeout(resolve, 10));
        assert.strictEqual(news.length, count);
        return news.at(-1);
    };

    assert.strictEqual((await order(checkout, 'guess')).status, 401);
    assert.strictEqual((await order({ ...checkout, amount: -1 })).status, 400);
    assert.strictEqual((await order({ ...checkout, returnUrl: 'javascript:alert(1)' })).status, 400);
    const { id, url: page } = await (await order(checkout)).json();
    assert.strictEqual(page, `http://pay.test/pay/${id}`);
    const html = await (await fetch(`${url}/pay/${id}`)).text();
    assert.ok(html.includes('₹499.00') && !html.includes('<b>One'));

    assert.strictEqual((await post(`/pay/${id}`, { outcome: 'free' })).status, 400);
    const paid = await post(`/pay/${id}`, { outcome: 'paid' });
    assert.deepStrictEqual([paid.status, paid.headers.get('location')], [303, checkout.returnUrl]);
    const { at, ...event } = await arrived(1);
    assert.deepStrictEqual(event, { orderId: 'o1', status: 'paid', amount: 49900, currency: 'INR' }, 'the second try worked');
    assert.ok(Date.parse(at));
    await post(`/pay/${id}`, { outcome: 'failed' }); // too late

    assert.ok((await (await fetch(url)).text()).includes('ann@example.com'));
    await post(`/payments/${id}/refund`);
    await post(`/payments/${id}/refund`);
    assert.strictEqual((await arrived(2)).status, 'refunded');
    assert.strictEqual((await fetch(`${url}/pay/nothing`)).status, 404);
});
