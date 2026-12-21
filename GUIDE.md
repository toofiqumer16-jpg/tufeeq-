# GUIDE — How This System Is Built (so you can change it yourself)

## The one idea: MVC + one front door

Every page goes through `public/index.php`. It reads the URL, matches it in
the `$routes` list, and calls a **Controller** method. The controller asks
**Models** (`app/Models/Model.php` + `app/Core/Database.php`) for data, then
loads a **View** (`app/Views/...`) inside a layout. CSS/JS/images live in
`public/assets/`. That is the whole architecture — no framework, no Composer.

Example: `GET /haircuts` → `HomeController::haircuts()` →
`Model::styles('haircut', true)` → `app/Views/home/styles.php` inside
`app/Views/layouts/main.php`.

## Where do I change...?

| Change | Where |
|---|---|
| Salon name, phone, address, hours | Admin → Salon Settings (no code) |
| Payment number / advance % / grace minutes | Admin → Salon Settings |
| Style prices, durations, photos | Admin → Haircut & Beard Styles |
| Barber names, photos, availability | Admin → Barbers |
| Working hours | Admin → Working Hours |
| Colors (black/gold) | `public/assets/css/style.css` top `:root` variables |
| Home page text/sections | `app/Views/home/index.php` |
| Menu links | `app/Views/layouts/main.php` |
| Booking steps | `app/Views/booking/form.php` + `public/assets/js/app.js` |
| Booking rules (slots, overlap, advance) | `app/Controllers/BookingController.php`, `app/Models/Model.php::freeSlots()` |
| WhatsApp message wording | `app/Services/WhatsAppService.php::bookingMessage()` |
| WhatsApp / gateway credentials | `config/config.php` (server only!) |
| Database connection | `config/config.php` → `db` |

## How double booking is prevented (3 layers)

1. Slot API only returns free slots (barber hours − existing bookings,
   using total haircut+beard duration).
2. Booking runs inside a DB **transaction** and re-checks overlap with
   `SELECT ... FOR UPDATE`.
3. `time_slots` gets one lock row per 15 minutes with
   `UNIQUE(barber_id, slot_date, start_time)` — two simultaneous bookings
   for the same chair cannot both succeed.

## How live rush works

`Model::liveStatus()` counts available barbers, barbers serving (queue
`serving` or a confirmed appointment happening now), waiting queue, and
estimates wait = waiting × average duration ÷ available barbers.
`public/assets/js/app.js` polls `/api/live-status` every 15 seconds.
Admin moves the queue in Admin → Live Queue (waiting → serving → done).

## How payment verification works

Booking creates appointment (`pending_payment`) + payment (`pending`,
transaction ID + proof image in private `uploads/payments/`).
Admin → Payments → View Proof → Verify sets payment `verified` and
appointment `confirmed`, and queues the WhatsApp confirmation.
Reject keeps the booking pending so the customer can send correct proof.

## Adding a new page (pattern)

1. Add a route line in `public/index.php` `$routes`.
2. Add a method in a controller that calls `$this->view('folder/page', [...])`.
3. Create `app/Views/folder/page.php`. Use `e($var)` for all output,
   `url('/path')` for links, `csrf_field()` inside every POST form.

## Rules to keep it safe

- Never put API secrets in JavaScript or views — only `config/config.php`.
- Always use `Database::run/one/all` with `?` placeholders (prepared
  statements); never glue user input into SQL strings.
- Escape output with `e()`. Keep `verify_csrf()` at the top of POST handlers.
- Back up the database in phpMyAdmin (Export) before big changes.
