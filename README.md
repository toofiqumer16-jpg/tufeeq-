# Smart Premium Hair Salon Booking & Management System

Premium black/gold hair salon system: online booking with 15% advance
(JazzCash/Easypaisa manual verification), live salon rush, customer / barber /
admin dashboards, WhatsApp notification structure, Chart.js analytics.

Stack: PHP 8.2+ (MVC, PDO prepared statements), MySQL, Bootstrap 5,
Font Awesome, Chart.js, AJAX polling. No Composer needed.

## XAMPP Installation (exact steps)

1. Install/start **XAMPP**: start **Apache** and **MySQL**.
   - If MySQL fails to start, another MySQL service may be using port 3306 —
     stop the other MySQL/MySQL80 service in `services.msc` first.
2. Extract the zip and copy the **`premium-hair-salon`** folder into
   `C:\xampp\htdocs\` so you have `C:\xampp\htdocs\premium-hair-salon\`.
3. Open `http://localhost/phpmyadmin` → **New** → create database named
   **`premium_hair_salon`** (collation `utf8mb4_general_ci`) → Create.
4. Select `premium_hair_salon` → **Import** → choose **`database.sql`**
   from the project folder → Go. (14 tables + sample data are created.)
5. Open the site: **`http://localhost/premium-hair-salon/public/`**
   (The root `.htaccess` also redirects `http://localhost/premium-hair-salon/`
   to `public/` when Apache rewrite is enabled.)
6. If your MySQL root has a password, edit `config/config.php` → `db` section.

> Do NOT re-import `database.sql` into a database that already has bookings —
> it drops and recreates tables. Import once on a fresh database.

## Demo Logins (change passwords after first login)

| Role | Email | Password |
|---|---|---|
| Admin | `admin@salon.local` | `admin123` |
| Barber (Ali) | `barber@salon.local` | `barber123` |
| Customer | `customer@salon.local` | `customer123` |

Login also accepts the phone number. Admin: Dashboard, Appointments,
Payments (verify advance → booking confirmed), Live Queue, Styles, Barbers,
Services, Customers, Reviews, Working Hours, Time Slots, WhatsApp
Notifications, Salon Settings.

To give Usman/Bilal a barber login: register a normal account, in phpMyAdmin
run `UPDATE users SET role='barber' WHERE email='...';`, then in
Admin → Barbers → Edit, put that user's ID in **User ID**.

## Payments (15% advance)

- Advance is **15%**, remaining **85%** at the salon (change in
  Admin → Salon Settings → `advance_percent`).
- Customer sends advance via **JazzCash/Easypaisa to `03470412614`**
  (change in Admin → Salon Settings → `payment_number`), then submits
  transaction ID + screenshot during booking.
- Booking stays **Pending Payment** until admin verifies in
  Admin → Payments (check your JazzCash/Easypaisa app first, view proof,
  click **Verify** → booking becomes Confirmed).
- Advance is non-refundable — shown clearly before checkout; cancellation
  details are stored.
- **Official merchant gateway:** structure is in
  `app/Services/PaymentGateway.php` + `config/config.php` → `gateways`.
  JazzCash/Easypaisa merchant APIs need credentials issued to the salon
  (merchant/store ID + secret keys) and their current docs. Until those are
  filled in (server-side only, never in JavaScript), the manual verification
  flow above is used. The system never fakes a gateway success.

## WhatsApp Notifications

Structure: `app/Services/WhatsAppService.php`, `notifications` table
(status/timestamps, duplicate protection), Admin → WhatsApp Notifications.

Message types: booking received, confirmation, reminder, appointment time
reached, late customer (+ configurable grace, default **90 minutes** in
Admin → Settings → `late_grace_minutes`), cancellation, reschedule.

To enable real sending, get a WhatsApp Business Cloud API app from Meta and
fill in `config/config.php` → `whatsapp` (`access_token`, `phone_number_id`).
Without credentials, messages are stored as **skipped** and the site works
normally. For automatic reminders/late messages, schedule the CLI script
every 5–10 minutes (Windows Task Scheduler or cron):

```
php C:\xampp\htdocs\premium-hair-salon\cron\notify.php
```

## Testing Checklist (5 minutes)

1. Home page loads, black/gold design, images show.
2. Haircut Styles = 12 styles, Beard Styles = 8 styles, prices/durations.
3. Live Salon Status updates itself (wait 15 seconds).
4. Book: service → Low Fade → Full Beard → Ali → tomorrow → pick a slot →
   new customer details → total Rs 1,400, advance Rs 210, remaining Rs 1,190 →
   JazzCash, any transaction ID, upload any JPG screenshot, accept policy.
5. Confirmation page shows booking ID `SAL-...`, status Pending Payment.
6. Login as admin → Payments → View Proof → Verify.
7. Login as that customer → booking is Confirmed; try Reschedule and Cancel.
8. Book the same barber/date/time again → that slot no longer appears.
9. Login as barber → today's/upcoming appointments, availability toggle.
10. Admin dashboard charts show; Admin → Settings change salon name → refresh site.

## Security

`password_hash`/`password_verify`, PDO prepared statements everywhere,
CSRF tokens on all forms, secure session cookie (HttpOnly, SameSite),
role-based access (admin/barber/customer), upload validation (JPG/PNG/WEBP,
5MB, random filenames; payment proofs stored outside `public/` and only
viewable by admin), output escaping against XSS, booking transactions +
unique slot locks against double booking. Secrets live only in
`config/config.php` (or environment variables) — never in frontend JS.

## Folder Structure

```
premium-hair-salon/
  config/config.php        DB + WhatsApp + gateway config (server only)
  database.sql             14 tables + seed data
  app/Core/                Database (PDO), helpers, base Controller
  app/Models/Model.php     styles/barbers/slots/live-status queries
  app/Controllers/         Home, Auth, Booking, Customer, Barber, Admin, Api
  app/Views/               layouts, home, auth, booking, customer, barber, admin
  app/Services/            WhatsAppService, PaymentGateway
  public/                  index.php (router), assets/css|js|images  <- web root
  uploads/payments/        private payment proofs (admin-only view)
  cron/notify.php          reminders / late messages (CLI)
```

For production, point the domain document root to `public/` only.
