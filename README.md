# FAIZANÉ — Beyond Time

A responsive luxury-watch storefront prototype built with plain HTML, CSS and JavaScript.

## Run locally

Open `index.html` in a browser. No build tools are required.

## Included

- Four collections: Men's Luxury, Women's Watches, Smart Watches, Classic & Automatic
- Responsive luxury storefront design
- Product filtering and add-to-bag controls
- Cart quantities, removal and subtotal calculation
- Checkout form in PKR
- Cash on Delivery demo checkout
- Browser-local demo order history storage (`localStorage`)

## Important before accepting real orders

This is a front-end prototype, not a live commerce system. Orders are stored only in the customer's browser and are **not sent to the store owner**. Never publish it as a live ordering service in its current state.

To launch real commerce, connect:

1. A secure server/database for products, customers and orders (for example, Supabase or a hosted Node backend).
2. Server-side order creation, inventory checks, validation, spam protection and an owner/admin dashboard.
3. A Pakistan-supported payment gateway account for Easypaisa, JazzCash and card payments. Gateway credentials and payment verification must remain server-side; do not put secret keys in browser JavaScript.
4. A real business contact number/email, delivery policy, returns policy, privacy policy and terms.
5. COD order notifications (email/SMS/WhatsApp provider) and order status updates.

The online payment choices are intentionally disabled until a verified gateway integration is configured. Do not collect card details directly on this website.

## Deploying the front-end preview

You can upload the contents of this folder to a GitHub repository and enable GitHub Pages. GitHub Pages hosts the static preview only; it does not provide the backend needed for real orders or payments.

## Editing products

Edit the `products` array near the top of `app.js`. Prices are in PKR. Replace sample names, prices and image URLs with verified product information and images you have rights to use.
