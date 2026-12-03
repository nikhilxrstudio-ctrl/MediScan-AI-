const GEMINI_UPSTREAM_ORIGIN = 'https://generativelanguage.googleapis.com';
const STRIPE_API_BASE = 'https://api.stripe.com/v1';
const STRIPE_API_VERSION = '2024-06-20';
const MAX_PAYLOAD_BYTES = 26 * 1024 * 1024;
const GENERATE_PATH_PATTERN =
  /^\/v1beta\/models\/([a-zA-Z0-9._-]+):generateContent$/;

const STRIPE_PLAN_CATALOG = {
  plus_monthly: {
    envPriceKey: 'STRIPE_PRICE_PLUS_MONTHLY',
    productName: 'MediVault Plus',
    interval: 'month',
    unitAmount: 9900,
    currency: 'inr',
  },
  plus_yearly: {
    envPriceKey: 'STRIPE_PRICE_PLUS_YEARLY',
    productName: 'MediVault Plus',
    interval: 'year',
    unitAmount: 99900,
    currency: 'inr',
  },
  premium_monthly: {
    envPriceKey: 'STRIPE_PRICE_PREMIUM_MONTHLY',
    productName: 'MediVault Premium',
    interval: 'month',
    unitAmount: 19900,
    currency: 'inr',
  },
  premium_yearly: {
    envPriceKey: 'STRIPE_PRICE_PREMIUM_YEARLY',
    productName: 'MediVault Premium',
    interval: 'year',
    unitAmount: 199900,
    currency: 'inr',
  },
};

function jsonResponse(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'no-store',
    },
  });
}

async function readJsonBody(request, maxBytes = MAX_PAYLOAD_BYTES) {
  const contentLengthHeader = request.headers.get('content-length');
  if (contentLengthHeader) {
    const length = Number(contentLengthHeader);
    if (Number.isFinite(length) && length > maxBytes) {
      return {
        error: jsonResponse(
          { error: { message: 'Payload exceeds maximum allowed size.' } },
          413,
        ),
      };
    }
  }

  let rawBody;
  try {
    rawBody = await request.text();
  } catch {
    return {
      error: jsonResponse(
        { error: { message: 'Unable to read request body.' } },
        400,
      ),
    };
  }

  if (!rawBody || rawBody.length > maxBytes) {
    return {
      error: jsonResponse(
        { error: { message: 'Invalid or oversized request payload.' } },
        400,
      ),
    };
  }

  try {
    return { rawBody, parsed: JSON.parse(rawBody) };
  } catch {
    return {
      error: jsonResponse(
        { error: { message: 'Request body must be valid JSON.' } },
        400,
      ),
    };
  }
}

async function stripeRequest(stripeSecretKey, path, { method = 'GET', params = null } = {}) {
  const headers = {
    Authorization: `Bearer ${stripeSecretKey}`,
    'Stripe-Version': STRIPE_API_VERSION,
  };

  let body;
  let fullUrl = `${STRIPE_API_BASE}${path}`;
  if (params && method === 'GET') {
    const query = new URLSearchParams();
    for (const [key, value] of params) {
      if (value !== undefined && value !== null && value !== '') {
        query.append(key, String(value));
      }
    }
    const qs = query.toString();
    if (qs) {
      fullUrl += (fullUrl.includes('?') ? '&' : '?') + qs;
    }
  } else if (params) {
    headers['Content-Type'] = 'application/x-www-form-urlencoded';
    const form = new URLSearchParams();
    for (const [key, value] of params) {
      if (value !== undefined && value !== null && value !== '') {
        form.append(key, String(value));
      }
    }
    body = form.toString();
  }

  const response = await fetch(fullUrl, { method, headers, body });
  const data = await response.json().catch(() => ({}));
  if (!response.ok) {
    const message =
      (data && data.error && data.error.message) ||
      `Stripe API request failed with status ${response.status}.`;
    const err = new Error(message);
    err.status = response.status;
    throw err;
  }
  return data;
}

async function findOrCreateCustomer(stripeSecretKey, { name, email }) {
  const normalizedEmail = (email || '').trim().toLowerCase();
  const normalizedName = (name || '').trim() || 'MediVault Customer';

  if (normalizedEmail) {
    const existing = await stripeRequest(stripeSecretKey, '/customers', {
      method: 'GET',
      params: [
        ['email', normalizedEmail],
        ['limit', '1'],
      ],
    });
    if (existing && Array.isArray(existing.data) && existing.data.length > 0) {
      return existing.data[0];
    }
  }

  return stripeRequest(stripeSecretKey, '/customers', {
    method: 'POST',
    params: [
      ['name', normalizedName],
      ['email', normalizedEmail || undefined],
      ['address[line1]', 'Digital Subscription'],
      ['address[city]', 'Mumbai'],
      ['address[state]', 'MH'],
      ['address[postal_code]', '400001'],
      ['address[country]', 'IN'],
    ],
  });
}

async function resolveStripePriceId(env, stripeSecretKey, spec) {
  const envOverride = (env[spec.envPriceKey] || '').trim();
  if (envOverride) {
    return envOverride;
  }

  const priceList = await stripeRequest(stripeSecretKey, '/prices', {
    method: 'GET',
    params: [
      ['active', 'true'],
      ['currency', spec.currency],
      ['type', 'recurring'],
      ['limit', '50'],
      ['expand[]', 'data.product'],
    ],
  });

  const prices = Array.isArray(priceList && priceList.data) ? priceList.data : [];
  const targetName = spec.productName.toLowerCase();

  const exactProductMatch = prices.find((price) => {
    const productName =
      price.product && typeof price.product === 'object'
        ? String(price.product.name || '').trim().toLowerCase()
        : '';
    return (
      productName === targetName &&
      price.unit_amount === spec.unitAmount &&
      price.recurring &&
      price.recurring.interval === spec.interval
    );
  });
  if (exactProductMatch) {
    return exactProductMatch.id;
  }

  const amountIntervalMatch = prices.find(
    (price) =>
      price.unit_amount === spec.unitAmount &&
      price.recurring &&
      price.recurring.interval === spec.interval,
  );
  if (amountIntervalMatch) {
    return amountIntervalMatch.id;
  }

  const createdPrice = await stripeRequest(stripeSecretKey, '/prices', {
    method: 'POST',
    params: [
      ['currency', spec.currency],
      ['unit_amount', String(spec.unitAmount)],
      ['recurring[interval]', spec.interval],
      ['product_data[name]', spec.productName],
    ],
  });
  return createdPrice.id;
}

function inferPlanIdFromSubscription(subscription) {
  const metaPlan =
    subscription &&
    subscription.metadata &&
    typeof subscription.metadata.plan_id === 'string'
      ? subscription.metadata.plan_id.trim().toLowerCase()
      : '';
  if (metaPlan && STRIPE_PLAN_CATALOG[metaPlan]) {
    return metaPlan;
  }

  const firstItem =
    subscription &&
    subscription.items &&
    Array.isArray(subscription.items.data) &&
    subscription.items.data[0];
  const price = firstItem && firstItem.price;
  if (!price) return '';

  for (const [planId, spec] of Object.entries(STRIPE_PLAN_CATALOG)) {
    if (
      price.unit_amount === spec.unitAmount &&
      price.currency === spec.currency &&
      price.recurring &&
      price.recurring.interval === spec.interval
    ) {
      return planId;
    }
  }
  return '';
}

function extractSubscriptionPeriod(subscription) {
  const firstItem =
    subscription &&
    subscription.items &&
    Array.isArray(subscription.items.data) &&
    subscription.items.data[0];

  const currentPeriodStart =
    (subscription && subscription.current_period_start) ||
    (firstItem && firstItem.current_period_start) ||
    (subscription && subscription.start_date) ||
    (subscription && subscription.created) ||
    null;

  const currentPeriodEnd =
    (subscription && subscription.current_period_end) ||
    (firstItem && firstItem.current_period_end) ||
    null;

  return { currentPeriodStart, currentPeriodEnd };
}

function isSubscriptionActive(subscription) {
  if (!subscription) return false;
  if (subscription.status === 'active' || subscription.status === 'trialing') {
    return true;
  }
  const piStatus =
    subscription.latest_invoice &&
    subscription.latest_invoice.payment_intent &&
    subscription.latest_invoice.payment_intent.status;
  return piStatus === 'succeeded';
}

async function handleCreateSubscription(request, env) {
  const stripeSecretKey = (env.STRIPE_SECRET_KEY || '').trim();
  if (!stripeSecretKey) {
    return jsonResponse(
      {
        error: {
          message:
            'Server STRIPE_SECRET_KEY secret is not configured on this Worker.',
        },
      },
      500,
    );
  }

  const { parsed, error } = await readJsonBody(request, 64 * 1024);
  if (error) return error;

  const planId = String((parsed && parsed.plan_id) || '')
    .trim()
    .toLowerCase();
  const spec = STRIPE_PLAN_CATALOG[planId];
  if (!spec) {
    return jsonResponse(
      { error: { message: 'Invalid or unsupported subscription plan_id.' } },
      400,
    );
  }

  const customerName = String((parsed && parsed.customer_name) || '').trim();
  const customerEmail = String((parsed && parsed.customer_email) || '').trim();

  try {
    const customer = await findOrCreateCustomer(stripeSecretKey, {
      name: customerName,
      email: customerEmail,
    });
    const ephemeralKey = await stripeRequest(stripeSecretKey, '/ephemeral_keys', {
      method: 'POST',
      params: [['customer', customer.id]],
    });
    const priceId = await resolveStripePriceId(env, stripeSecretKey, spec);
    const currentSubscriptionId = String(
      (parsed && parsed.current_subscription_id) || '',
    ).trim();

    if (currentSubscriptionId) {
      try {
        const existingSub = await stripeRequest(
          stripeSecretKey,
          `/subscriptions/${encodeURIComponent(currentSubscriptionId)}`,
          { method: 'GET' },
        );
        const existingItemId =
          existingSub &&
          existingSub.items &&
          Array.isArray(existingSub.items.data) &&
          existingSub.items.data[0] &&
          existingSub.items.data[0].id;

        if (existingItemId && isSubscriptionActive(existingSub)) {
          const updatedSub = await stripeRequest(
            stripeSecretKey,
            `/subscriptions/${encodeURIComponent(currentSubscriptionId)}`,
            {
              method: 'POST',
              params: [
                ['items[0][id]', existingItemId],
                ['items[0][price]', priceId],
                ['proration_behavior', 'always_invoice'],
                ['payment_behavior', 'pending_if_incomplete'],
                ['metadata[plan_id]', planId],
                ['metadata[app]', 'MediVault AI'],
                ['expand[]', 'latest_invoice.payment_intent'],
              ],
            },
          );
          const updatedSecret =
            updatedSub &&
            updatedSub.latest_invoice &&
            updatedSub.latest_invoice.payment_intent &&
            updatedSub.latest_invoice.payment_intent.client_secret;
          const piStatus =
            updatedSub &&
            updatedSub.latest_invoice &&
            updatedSub.latest_invoice.payment_intent &&
            updatedSub.latest_invoice.payment_intent.status;
          const alreadyPaid =
            !updatedSecret ||
            piStatus === 'succeeded' ||
            updatedSub.status === 'active';

          const updatedPeriod = extractSubscriptionPeriod(updatedSub);
          return jsonResponse({
            subscriptionId: updatedSub.id,
            customerId: updatedSub.customer,
            ephemeralKey: ephemeralKey.secret,
            paymentIntentClientSecret: updatedSecret || '',
            alreadyPaid,
            currentPeriodStart: updatedPeriod.currentPeriodStart,
            currentPeriodEnd: updatedPeriod.currentPeriodEnd,
            planId,
            currency: spec.currency,
            unitAmount: spec.unitAmount,
          });
        }
      } catch {
        // Fall back to creating a fresh subscription if the prior one is unavailable.
      }
    }

    const subscription = await stripeRequest(stripeSecretKey, '/subscriptions', {
      method: 'POST',
      params: [
        ['customer', customer.id],
        ['items[0][price]', priceId],
        ['payment_behavior', 'default_incomplete'],
        ['payment_settings[save_default_payment_method]', 'on_subscription'],
        ['metadata[plan_id]', planId],
        ['metadata[app]', 'MediVault AI'],
        ['expand[]', 'latest_invoice.payment_intent'],
      ],
    });

    const clientSecret =
      subscription &&
      subscription.latest_invoice &&
      subscription.latest_invoice.payment_intent &&
      subscription.latest_invoice.payment_intent.client_secret;

    if (!clientSecret) {
      return jsonResponse(
        {
          error: {
            message:
              'Stripe did not return a payment intent client secret for this subscription.',
          },
        },
        502,
      );
    }

    const createdPeriod = extractSubscriptionPeriod(subscription);
    return jsonResponse({
      subscriptionId: subscription.id,
      customerId: customer.id,
      ephemeralKey: ephemeralKey.secret,
      paymentIntentClientSecret: clientSecret,
      alreadyPaid: false,
      currentPeriodStart: createdPeriod.currentPeriodStart,
      currentPeriodEnd: createdPeriod.currentPeriodEnd,
      planId,
      currency: spec.currency,
      unitAmount: spec.unitAmount,
    });
  } catch (err) {
    return jsonResponse(
      {
        error: {
          message: err.message || 'Unable to initialize Stripe subscription.',
        },
      },
      err.status || 502,
    );
  }
}

async function handleVerifySubscription(request, env) {
  const stripeSecretKey = (env.STRIPE_SECRET_KEY || '').trim();
  if (!stripeSecretKey) {
    return jsonResponse(
      {
        error: {
          message:
            'Server STRIPE_SECRET_KEY secret is not configured on this Worker.',
        },
      },
      500,
    );
  }

  const { parsed, error } = await readJsonBody(request, 64 * 1024);
  if (error) return error;

  const subscriptionId = String((parsed && parsed.subscription_id) || '').trim();
  const customerEmail = String((parsed && parsed.customer_email) || '')
    .trim()
    .toLowerCase();

  try {
    if (subscriptionId) {
      const subscription = await stripeRequest(
        stripeSecretKey,
        `/subscriptions/${encodeURIComponent(subscriptionId)}`,
        {
          method: 'GET',
          params: [['expand[]', 'latest_invoice.payment_intent']],
        },
      );
      const active = isSubscriptionActive(subscription);
      const period = extractSubscriptionPeriod(subscription);
      return jsonResponse({
        active,
        subscriptionId: subscription.id,
        customerId: subscription.customer,
        planId: inferPlanIdFromSubscription(subscription),
        status: subscription.status,
        currentPeriodStart: period.currentPeriodStart,
        currentPeriodEnd: period.currentPeriodEnd,
      });
    }

    if (customerEmail) {
      const customers = await stripeRequest(stripeSecretKey, '/customers', {
        method: 'GET',
        params: [
          ['email', customerEmail],
          ['limit', '5'],
        ],
      });
      const list = Array.isArray(customers && customers.data)
        ? customers.data
        : [];
      for (const customer of list) {
        const subs = await stripeRequest(stripeSecretKey, '/subscriptions', {
          method: 'GET',
          params: [
            ['customer', customer.id],
            ['limit', '10'],
          ],
        });
        const subList = Array.isArray(subs && subs.data) ? subs.data : [];
        const match = subList.find((sub) => isSubscriptionActive(sub));
        if (match) {
          const period = extractSubscriptionPeriod(match);
          return jsonResponse({
            active: true,
            subscriptionId: match.id,
            customerId: customer.id,
            planId: inferPlanIdFromSubscription(match),
            status: match.status,
            currentPeriodStart: period.currentPeriodStart,
            currentPeriodEnd: period.currentPeriodEnd,
          });
        }
      }
      return jsonResponse({
        active: false,
        planId: '',
        status: 'none',
      });
    }

    return jsonResponse(
      { error: { message: 'Provide subscription_id or customer_email.' } },
      400,
    );
  } catch (err) {
    return jsonResponse(
      {
        error: {
          message: err.message || 'Unable to verify Stripe subscription.',
        },
      },
      err.status || 502,
    );
  }
}

async function handleCancelSubscription(request, env) {
  const stripeSecretKey = (env.STRIPE_SECRET_KEY || '').trim();
  if (!stripeSecretKey) {
    return jsonResponse(
      {
        error: {
          message:
            'Server STRIPE_SECRET_KEY secret is not configured on this Worker.',
        },
      },
      500,
    );
  }

  const { parsed, error } = await readJsonBody(request, 64 * 1024);
  if (error) return error;

  let subscriptionId = String((parsed && parsed.subscription_id) || '').trim();
  const customerEmail = String((parsed && parsed.customer_email) || '')
    .trim()
    .toLowerCase();

  try {
    if (!subscriptionId && customerEmail) {
      const customers = await stripeRequest(stripeSecretKey, '/customers', {
        method: 'GET',
        params: [
          ['email', customerEmail],
          ['limit', '5'],
        ],
      });
      const list = Array.isArray(customers && customers.data)
        ? customers.data
        : [];
      for (const customer of list) {
        const subs = await stripeRequest(stripeSecretKey, '/subscriptions', {
          method: 'GET',
          params: [
            ['customer', customer.id],
            ['limit', '10'],
          ],
        });
        const subList = Array.isArray(subs && subs.data) ? subs.data : [];
        const match = subList.find((sub) => isSubscriptionActive(sub));
        if (match && match.id) {
          subscriptionId = match.id;
          break;
        }
      }
    }

    if (!subscriptionId) {
      return jsonResponse({
        canceled: true,
        subscriptionId: '',
        status: 'canceled',
      });
    }

    try {
      const canceledSub = await stripeRequest(
        stripeSecretKey,
        `/subscriptions/${encodeURIComponent(subscriptionId)}`,
        { method: 'DELETE' },
      );
      return jsonResponse({
        canceled: true,
        subscriptionId: canceledSub.id || subscriptionId,
        status: canceledSub.status || 'canceled',
      });
    } catch (err) {
      const msg = String((err && err.message) || '').toLowerCase();
      if (err.status === 404 || msg.includes('already canceled') || msg.includes('no such subscription')) {
        return jsonResponse({
          canceled: true,
          subscriptionId,
          status: 'canceled',
        });
      }
      throw err;
    }
  } catch (err) {
    return jsonResponse(
      {
        error: {
          message: err.message || 'Unable to cancel Stripe subscription.',
        },
      },
      err.status || 502,
    );
  }
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === 'GET' && url.pathname === '/health') {
      return jsonResponse({
        ok: true,
        service: 'medivault-ai-proxy',
        configured: Boolean(env.GEMINI_API_KEY && env.GEMINI_API_KEY.trim()),
        stripe_configured: Boolean(
          env.STRIPE_SECRET_KEY && env.STRIPE_SECRET_KEY.trim(),
        ),
      });
    }

    if (request.method !== 'POST') {
      return jsonResponse(
        { error: { message: 'Method not allowed. Use POST.' } },
        405,
      );
    }

    if (url.pathname === '/stripe/create-subscription') {
      return handleCreateSubscription(request, env);
    }

    if (url.pathname === '/stripe/verify-subscription') {
      return handleVerifySubscription(request, env);
    }

    if (url.pathname === '/stripe/cancel-subscription') {
      return handleCancelSubscription(request, env);
    }

    const apiKey = (env.GEMINI_API_KEY || '').trim();
    if (!apiKey) {
      return jsonResponse(
        {
          error: {
            message:
              'Server GEMINI_API_KEY secret is not configured on this Worker.',
          },
        },
        500,
      );
    }

    const match = url.pathname.match(GENERATE_PATH_PATTERN);
    const requestedModel = match
      ? match[1]
      : (env.ALLOWED_MODEL || 'gemini-3.5-flash-lite').trim();

    if (url.pathname !== '/' && !match) {
      return jsonResponse(
        { error: { message: 'Unsupported proxy endpoint path.' } },
        404,
      );
    }

    const { rawBody, parsed, error } = await readJsonBody(request, MAX_PAYLOAD_BYTES);
    if (error) return error;

    if (!parsed || !Array.isArray(parsed.contents) || parsed.contents.length === 0) {
      return jsonResponse(
        {
          error: {
            message: 'Missing required Gemini `contents` payload.',
          },
        },
        400,
      );
    }

    const upstreamUrl = `${GEMINI_UPSTREAM_ORIGIN}/v1beta/models/${encodeURIComponent(requestedModel)}:generateContent`;

    const upstreamResponse = await fetch(upstreamUrl, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-goog-api-key': apiKey,
      },
      body: rawBody,
    });

    const responseText = await upstreamResponse.text();
    return new Response(responseText, {
      status: upstreamResponse.status,
      headers: {
        'Content-Type':
          upstreamResponse.headers.get('Content-Type') ||
          'application/json; charset=utf-8',
        'Cache-Control': 'no-store',
      },
    });
  },
};
