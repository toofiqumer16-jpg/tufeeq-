-- Smart Premium Hair Salon Booking & Management System
-- Import: create database premium_hair_salon in phpMyAdmin, select it, Import this file.
SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS notifications, queue, reviews, payments, time_slots, appointments,
  barber_schedules, barber_services, styles, services, barbers, admins, users, salon_settings;

CREATE TABLE users (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  email VARCHAR(190) NOT NULL UNIQUE,
  phone VARCHAR(30) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('admin','barber','customer') NOT NULL DEFAULT 'customer',
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_users_role (role)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE admins (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL UNIQUE,
  permissions VARCHAR(255) DEFAULT 'all',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_admins_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE barbers (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NULL UNIQUE,
  name VARCHAR(120) NOT NULL,
  photo VARCHAR(255) DEFAULT 'images/barber-placeholder.jpg',
  description TEXT,
  experience_years INT NOT NULL DEFAULT 0,
  specialization VARCHAR(190) DEFAULT '',
  is_available TINYINT(1) NOT NULL DEFAULT 1,
  sort_order INT NOT NULL DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_barbers_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE services (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  slug VARCHAR(120) NOT NULL UNIQUE,
  description TEXT,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE styles (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  category ENUM('haircut','beard') NOT NULL,
  description TEXT,
  price DECIMAL(10,2) NOT NULL DEFAULT 0,
  duration_minutes INT NOT NULL DEFAULT 30,
  image VARCHAR(255) DEFAULT 'images/style-placeholder.jpg',
  is_available TINYINT(1) NOT NULL DEFAULT 1,
  sort_order INT NOT NULL DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_styles_category (category, is_available)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE barber_services (
  barber_id BIGINT UNSIGNED NOT NULL,
  service_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (barber_id, service_id),
  CONSTRAINT fk_bs_barber FOREIGN KEY (barber_id) REFERENCES barbers(id) ON DELETE CASCADE,
  CONSTRAINT fk_bs_service FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE barber_schedules (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  barber_id BIGINT UNSIGNED NOT NULL,
  day_of_week TINYINT NOT NULL, -- 0=Sunday ... 6=Saturday
  start_time TIME NOT NULL DEFAULT '10:00:00',
  end_time TIME NOT NULL DEFAULT '22:00:00',
  is_working TINYINT(1) NOT NULL DEFAULT 1,
  UNIQUE KEY uq_schedule (barber_id, day_of_week),
  CONSTRAINT fk_sched_barber FOREIGN KEY (barber_id) REFERENCES barbers(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE appointments (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  booking_code VARCHAR(40) NOT NULL UNIQUE,
  user_id BIGINT UNSIGNED NOT NULL,
  barber_id BIGINT UNSIGNED NOT NULL,
  service_id BIGINT UNSIGNED NOT NULL,
  haircut_style_id BIGINT UNSIGNED NOT NULL,
  beard_style_id BIGINT UNSIGNED NULL,
  appointment_date DATE NOT NULL,
  start_time TIME NOT NULL,
  end_time TIME NOT NULL,
  duration_minutes INT NOT NULL,
  total_amount DECIMAL(10,2) NOT NULL,
  advance_amount DECIMAL(10,2) NOT NULL,
  remaining_amount DECIMAL(10,2) NOT NULL,
  status ENUM('pending_payment','confirmed','completed','cancelled','no_show') NOT NULL DEFAULT 'pending_payment',
  reschedule_count INT NOT NULL DEFAULT 0,
  cancel_reason VARCHAR(255) NULL,
  cancelled_at DATETIME NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_appt_barber_date (barber_id, appointment_date, status),
  INDEX idx_appt_user (user_id, appointment_date),
  CONSTRAINT fk_appt_user FOREIGN KEY (user_id) REFERENCES users(id),
  CONSTRAINT fk_appt_barber FOREIGN KEY (barber_id) REFERENCES barbers(id),
  CONSTRAINT fk_appt_service FOREIGN KEY (service_id) REFERENCES services(id),
  CONSTRAINT fk_appt_haircut FOREIGN KEY (haircut_style_id) REFERENCES styles(id),
  CONSTRAINT fk_appt_beard FOREIGN KEY (beard_style_id) REFERENCES styles(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE time_slots (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  barber_id BIGINT UNSIGNED NOT NULL,
  appointment_id BIGINT UNSIGNED NOT NULL,
  slot_date DATE NOT NULL,
  start_time TIME NOT NULL,
  end_time TIME NOT NULL,
  status ENUM('booked','blocked') NOT NULL DEFAULT 'booked',
  UNIQUE KEY uq_slot_lock (barber_id, slot_date, start_time),
  INDEX idx_slots_date (slot_date),
  CONSTRAINT fk_slot_barber FOREIGN KEY (barber_id) REFERENCES barbers(id) ON DELETE CASCADE,
  CONSTRAINT fk_slot_appt FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE payments (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  appointment_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  method ENUM('jazzcash','easypaisa','cash','card') NOT NULL,
  amount DECIMAL(10,2) NOT NULL,
  type ENUM('advance','remaining','full') NOT NULL DEFAULT 'advance',
  transaction_id VARCHAR(120) NOT NULL,
  proof_image VARCHAR(255) NULL,
  status ENUM('pending','verified','rejected') NOT NULL DEFAULT 'pending',
  verified_by BIGINT UNSIGNED NULL,
  verified_at DATETIME NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_pay_status (status),
  CONSTRAINT fk_pay_appt FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE CASCADE,
  CONSTRAINT fk_pay_user FOREIGN KEY (user_id) REFERENCES users(id),
  CONSTRAINT fk_pay_verifier FOREIGN KEY (verified_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE reviews (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  appointment_id BIGINT UNSIGNED NOT NULL UNIQUE,
  user_id BIGINT UNSIGNED NOT NULL,
  barber_id BIGINT UNSIGNED NOT NULL,
  rating TINYINT NOT NULL,
  comment TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_rev_appt FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE CASCADE,
  CONSTRAINT fk_rev_user FOREIGN KEY (user_id) REFERENCES users(id),
  CONSTRAINT fk_rev_barber FOREIGN KEY (barber_id) REFERENCES barbers(id) ON DELETE CASCADE,
  CONSTRAINT chk_rating CHECK (rating BETWEEN 1 AND 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE notifications (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NULL,
  appointment_id BIGINT UNSIGNED NULL,
  type VARCHAR(60) NOT NULL,
  channel ENUM('whatsapp','internal') NOT NULL DEFAULT 'whatsapp',
  recipient VARCHAR(60) NOT NULL DEFAULT '',
  message TEXT NOT NULL,
  status ENUM('pending','sent','failed','skipped') NOT NULL DEFAULT 'pending',
  dedupe_key CHAR(64) NOT NULL UNIQUE,
  error VARCHAR(500) NULL,
  sent_at DATETIME NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_notif_status (status),
  CONSTRAINT fk_notif_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
  CONSTRAINT fk_notif_appt FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE salon_settings (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  setting_key VARCHAR(120) NOT NULL UNIQUE,
  setting_value TEXT,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE queue (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  appointment_id BIGINT UNSIGNED NOT NULL,
  barber_id BIGINT UNSIGNED NOT NULL,
  position INT NOT NULL DEFAULT 1,
  status ENUM('waiting','serving','done') NOT NULL DEFAULT 'waiting',
  checked_in_at DATETIME NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_queue_day (status, created_at),
  CONSTRAINT fk_queue_appt FOREIGN KEY (appointment_id) REFERENCES appointments(id) ON DELETE CASCADE,
  CONSTRAINT fk_queue_barber FOREIGN KEY (barber_id) REFERENCES barbers(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

SET FOREIGN_KEY_CHECKS = 1;

-- Demo users (change passwords after first login!)
-- admin@salon.local / admin123 | barber@salon.local / barber123 | customer@salon.local / customer123
INSERT INTO users (id,name,email,phone,password_hash,role) VALUES
(1,'Salon Admin','admin@salon.local','03000000001','$2y$10$RNUS8EAXD5DYt5SuWeI6luAHndXUEzZkR7nHr7uy4gxN7bWHmmYAa','admin'),
(2,'Ali Barber','barber@salon.local','03000000002','$2y$10$YVfwrv4YUu0pIJ95683e3.sogO6Zwg9JGV93kGJEPirLjuBvUCCTu','barber'),
(3,'Demo Customer','customer@salon.local','03000000003','$2y$10$MuGwVKo/CFuaFL3aIxIHkOmFAdLWETe1k8yvip0CoFFeVyg2LkL5W','customer');
INSERT INTO admins (user_id,permissions) VALUES (1,'all');

INSERT INTO services (id,name,slug,description) VALUES
(1,'Haircut','haircut','Premium haircut service with consultation, wash guidance and styling finish.'),
(2,'Haircut + Beard Grooming','haircut-beard','Complete look: haircut plus beard style, line-up and finishing.');

INSERT INTO styles (name,category,description,price,duration_minutes,image,sort_order) VALUES
('Low Fade','haircut','Clean low fade with natural blend and sharp edges.',800,30,'images/low-fade.jpg',1),
('Mid Fade','haircut','Balanced mid fade, the most popular modern look.',800,30,'images/mid-fade.jpg',2),
('High Fade','haircut','Bold high fade with strong contrast on top.',900,35,'images/high-fade.jpg',3),
('Skin Fade','haircut','Razor skin fade blended to zero.',1000,40,'images/skin-fade.jpg',4),
('Taper Fade','haircut','Classic taper around ears and neckline.',700,30,'images/taper-fade.jpg',5),
('Crew Cut','haircut','Short, neat and low maintenance crew cut.',600,25,'images/crew-cut.jpg',6),
('Buzz Cut','haircut','Even buzz cut with clean hairline.',500,20,'images/buzz-cut.jpg',7),
('Pompadour','haircut','Volume pompadour styled with premium finish.',1200,45,'images/pompadour.jpg',8),
('Quiff','haircut','Modern quiff with textured top.',1000,40,'images/quiff.jpg',9),
('Undercut','haircut','Disconnected undercut with styled top.',1000,40,'images/undercut.jpg',10),
('Classic Haircut','haircut','Timeless scissor haircut for a gentleman look.',800,35,'images/classic-haircut.jpg',11),
('Kids Haircut','haircut','Gentle kids haircut with patience and care.',500,25,'images/kids-haircut.jpg',12),
('Full Beard','beard','Full beard shaping, trimming and conditioning.',600,25,'images/full-beard.jpg',1),
('French Beard','beard','Sharp French beard with clean cheek lines.',700,30,'images/french-beard.jpg',2),
('Stubble Beard','beard','Even stubble length with tidy edges.',400,15,'images/stubble-beard.jpg',3),
('Goatee','beard','Classic goatee shape and line-up.',500,20,'images/goatee.jpg',4),
('Beard Fade','beard','Beard faded into the haircut seamlessly.',700,30,'images/beard-fade.jpg',5),
('Beard Line-up','beard','Razor line-up for cheeks and neckline.',400,15,'images/beard-lineup.jpg',6),
('Beard Trimming','beard','Beard trim, shape and hot towel finish.',500,20,'images/beard-trimming.jpg',7),
('Classic Beard Shape','beard','Traditional beard shape with premium oils.',600,25,'images/classic-beard.jpg',8);

INSERT INTO barbers (id,user_id,name,photo,description,experience_years,specialization,sort_order) VALUES
(1,2,'Ali','images/barber-ali.jpg','Master barber known for skin fades and sharp beard line-ups.',8,'Skin Fade & Beard Design',1),
(2,NULL,'Usman','images/barber-usman.jpg','Style specialist for pompadour, quiff and classic cuts.',6,'Pompadour & Classic Cuts',2),
(3,NULL,'Bilal','images/barber-bilal.jpg','Kids and family haircut expert with a gentle hand.',5,'Kids & Taper Cuts',3);

INSERT INTO barber_services (barber_id,service_id) VALUES (1,1),(1,2),(2,1),(2,2),(3,1),(3,2);

-- Working hours: every day 10:00-22:00 (edit in Admin > Working Hours)
INSERT INTO barber_schedules (barber_id,day_of_week,start_time,end_time,is_working)
SELECT b.id, d.day, '10:00:00', '22:00:00', 1 FROM barbers b
CROSS JOIN (SELECT 0 day UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6) d;

INSERT INTO salon_settings (setting_key,setting_value) VALUES
('salon_name','Smart Premium Hair Salon'),
('salon_address','Main Boulevard, Your City'),
('salon_phone','03470412614'),
('salon_email','hairsalon@gmail.com'),
('salon_hours','10:00 AM - 10:00 PM'),
('payment_number','03470412614'),
('advance_percent','15'),
('late_grace_minutes','90'),
('late_policy_enabled','1'),
('reschedule_min_hours','1.5'),
('max_reschedules','1'),
('cancel_min_hours','2'),
('slot_interval_minutes','30');
