-- SmartFinance core database migration
-- 000006_seed_taxonomy_v1.up.sql
-- Generated from catalog/taxonomy/v1.yaml. DO NOT EDIT DIRECTLY.

INSERT INTO core.taxonomy_versions (version, published_at, id_mapping)
VALUES (1, '2026-11-07 00:00:00+00', '[]'::jsonb)
ON CONFLICT (version) DO NOTHING;

-- Root categories (15)
INSERT INTO core.taxonomy_categories (
    id, parent_id, taxonomy_version, label_fa, label_en, description_fa, icon, color_token, kind, sort_order, is_active
) VALUES
    ('income', NULL, 1, 'درآمد', 'Income', NULL, 'savings', 'stamp-green', 'income', 1, 1),
    ('food', NULL, 1, 'خوراک', 'Food', NULL, 'restaurant', 'stamp-green', 'expense', 2, 1),
    ('transport', NULL, 1, 'حمل و نقل', 'Transport', NULL, 'directions_car', 'stamp-teal', 'expense', 3, 1),
    ('shopping', NULL, 1, 'خرید', 'Shopping', NULL, 'shopping_bag', 'stamp-purple', 'expense', 4, 1),
    ('bills', NULL, 1, 'قبوض', 'Bills', NULL, 'receipt_long', 'stamp-blue', 'expense', 5, 1),
    ('housing', NULL, 1, 'مسکن', 'Housing', NULL, 'home', 'stamp-blue', 'expense', 6, 1),
    ('health', NULL, 1, 'سلامت', 'Health', NULL, 'medical_services', 'stamp-red', 'expense', 7, 1),
    ('education', NULL, 1, 'آموزش', 'Education', NULL, 'school', 'stamp-blue', 'expense', 8, 1),
    ('entertainment', NULL, 1, 'سرگرمی', 'Entertainment', NULL, 'theaters', 'stamp-purple', 'expense', 9, 1),
    ('travel', NULL, 1, 'سفر', 'Travel', NULL, 'flight', 'stamp-teal', 'expense', 10, 1),
    ('personal', NULL, 1, 'شخصی', 'Personal', NULL, 'spa', 'stamp-amber', 'expense', 11, 1),
    ('financial', NULL, 1, 'مالی', 'Financial', NULL, 'account_balance', 'stamp-amber', 'expense', 12, 1),
    ('cash', NULL, 1, 'نقدی', 'Cash', NULL, 'local_atm', 'ink', 'expense', 13, 1),
    ('transfer', NULL, 1, 'انتقال', 'Transfer', NULL, 'swap_horiz', 'stamp-teal', 'transfer', 14, 1),
    ('other', NULL, 1, 'سایر', 'Other', NULL, 'more_horiz', 'faded-ink', 'any', 15, 1);

-- Leaf categories (47)
INSERT INTO core.taxonomy_categories (
    id, parent_id, taxonomy_version, label_fa, label_en, description_fa, icon, color_token, kind, sort_order, is_active
) VALUES
    ('income.salary', 'income', 1, 'حقوق', 'Salary', NULL, 'work_history', 'stamp-green', 'income', 16, 1),
    ('income.freelance', 'income', 1, 'درآمد آزاد', 'Freelance income', NULL, 'design_services', 'stamp-green', 'income', 17, 1),
    ('income.refund', 'income', 1, 'بازگشت وجه', 'Refund', NULL, 'undo', 'stamp-green', 'income', 18, 1),
    ('income.interest', 'income', 1, 'سود سپرده', 'Interest', NULL, 'trending_up', 'stamp-green', 'income', 19, 1),
    ('income.other', 'income', 1, 'سایر درآمدها', 'Other income', NULL, 'add_card', 'stamp-green', 'income', 20, 1),
    ('income.gift', 'income', 1, 'هدیه دریافتی', 'Gift received', NULL, 'card_giftcard', 'stamp-green', 'income', 21, 1),
    ('food.groceries', 'food', 1, 'خوراک و سوپرمارکت', 'Groceries', 'خرید مواد غذایی، میوه، نان و پروتئین', 'local_grocery_store', 'stamp-green', 'expense', 22, 1),
    ('food.restaurant', 'food', 1, 'رستوران و فست‌فود', 'Restaurants', 'رستوران، فست‌فود، غذای بیرون‌بر', 'restaurant', 'stamp-green', 'expense', 23, 1),
    ('food.cafe', 'food', 1, 'کافه و کافی‌شاپ', 'Cafes', 'کافی‌شاپ و نوشیدنی', 'local_cafe', 'stamp-green', 'expense', 24, 1),
    ('food.delivery', 'food', 1, 'سفارش آنلاین غذا', 'Food delivery', NULL, 'delivery_dining', 'stamp-green', 'expense', 25, 1),
    ('transport.ride_hailing', 'transport', 1, 'حمل‌ونقل و تاکسی اینترنتی', 'Ride hailing', 'اسنپ، تپسی و تاکسی', 'local_taxi', 'stamp-teal', 'expense', 26, 1),
    ('transport.fuel', 'transport', 1, 'سوخت', 'Fuel', NULL, 'local_gas_station', 'stamp-teal', 'expense', 27, 1),
    ('transport.public', 'transport', 1, 'حمل و نقل عمومی', 'Public transport', NULL, 'directions_bus', 'stamp-teal', 'expense', 28, 1),
    ('transport.parking_tolls', 'transport', 1, 'پارکینگ و عوارض', 'Parking and tolls', NULL, 'local_parking', 'stamp-teal', 'expense', 29, 1),
    ('transport.vehicle', 'transport', 1, 'تعمیر و نگهداری خودرو', 'Vehicle maintenance', NULL, 'car_repair', 'stamp-teal', 'expense', 30, 1),
    ('shopping.online', 'shopping', 1, 'فروشگاه اینترنتی', 'Online shopping', NULL, 'shopping_cart', 'stamp-purple', 'expense', 31, 1),
    ('shopping.clothing', 'shopping', 1, 'پوشاک و خرید شخصی', 'Clothing', 'لباس، کفش و اکسسوری', 'checkroom', 'stamp-purple', 'expense', 32, 1),
    ('shopping.electronics', 'shopping', 1, 'لوازم الکترونیکی', 'Electronics', NULL, 'devices', 'stamp-purple', 'expense', 33, 1),
    ('shopping.home', 'shopping', 1, 'لوازم خانه', 'Home goods', NULL, 'chair', 'stamp-purple', 'expense', 34, 1),
    ('bills.mobile', 'bills', 1, 'شارژ و قبض موبایل', 'Mobile top-up and bills', NULL, 'smartphone', 'stamp-blue', 'expense', 35, 1),
    ('bills.internet', 'bills', 1, 'قبوض و اینترنت', 'Internet', 'اینترنت خانگی و همراه', 'wifi', 'stamp-blue', 'expense', 36, 1),
    ('bills.utilities', 'bills', 1, 'آب، برق و گاز', 'Utilities', 'آب، برق و گاز', 'bolt', 'stamp-blue', 'expense', 37, 1),
    ('bills.subscriptions', 'bills', 1, 'اشتراک‌ها', 'Subscriptions', NULL, 'subscriptions', 'stamp-blue', 'expense', 38, 1),
    ('housing.rent', 'housing', 1, 'اجاره و شارژ ساختمان', 'Rent', 'هزینه‌های ثابت سکونت', 'apartment', 'stamp-blue', 'expense', 39, 1),
    ('housing.maintenance', 'housing', 1, 'تعمیرات منزل', 'Home maintenance', NULL, 'handyman', 'stamp-blue', 'expense', 40, 1),
    ('health.pharmacy', 'health', 1, 'دارو و داروخانه', 'Pharmacy', 'داروخانه و دارو', 'medication', 'stamp-red', 'expense', 41, 1),
    ('health.medical', 'health', 1, 'پزشکی و درمان', 'Medical', 'ویزیت پزشک، آزمایشگاه', 'stethoscope', 'stamp-red', 'expense', 42, 1),
    ('health.insurance', 'health', 1, 'بیمه', 'Insurance', NULL, 'health_and_safety', 'stamp-red', 'expense', 43, 1),
    ('education.tuition', 'education', 1, 'شهریه', 'Tuition', NULL, 'school', 'stamp-blue', 'expense', 44, 1),
    ('education.books_courses', 'education', 1, 'کتاب و دوره', 'Books and courses', NULL, 'menu_book', 'stamp-blue', 'expense', 45, 1),
    ('entertainment.streaming', 'entertainment', 1, 'فیلم و موسیقی', 'Streaming', NULL, 'movie', 'stamp-purple', 'expense', 46, 1),
    ('entertainment.games', 'entertainment', 1, 'بازی', 'Games', NULL, 'sports_esports', 'stamp-purple', 'expense', 47, 1),
    ('entertainment.events', 'entertainment', 1, 'سینما و رویداد', 'Cinema and events', NULL, 'confirmation_number', 'stamp-purple', 'expense', 48, 1),
    ('travel.tickets', 'travel', 1, 'بلیت', 'Tickets', NULL, 'airplane_ticket', 'stamp-teal', 'expense', 49, 1),
    ('travel.lodging', 'travel', 1, 'اقامت', 'Lodging', NULL, 'hotel', 'stamp-teal', 'expense', 50, 1),
    ('personal.care', 'personal', 1, 'آرایشی و بهداشتی', 'Personal care', NULL, 'spa', 'stamp-amber', 'expense', 51, 1),
    ('personal.gifts_donations', 'personal', 1, 'هدیه و خانواده', 'Gifts and donations', NULL, 'redeem', 'stamp-amber', 'expense', 52, 1),
    ('financial.bank_fees', 'financial', 1, 'کارمزد و خدمات مالی', 'Bank fees', NULL, 'request_quote', 'stamp-amber', 'expense', 53, 1),
    ('financial.loan_payment', 'financial', 1, 'قسط وام', 'Loan payment', NULL, 'payments', 'stamp-amber', 'expense', 54, 1),
    ('financial.taxes', 'financial', 1, 'مالیات و عوارض دولتی', 'Taxes and government fees', NULL, 'gavel', 'stamp-amber', 'expense', 55, 1),
    ('financial.investment', 'financial', 1, 'سرمایه‌گذاری و رمزارز', 'Investment', NULL, 'currency_bitcoin', 'stamp-amber', 'expense', 56, 1),
    ('financial.lending', 'financial', 1, 'قرض و بدهی', 'Lending & debt', NULL, 'handshake', 'stamp-amber', 'expense', 57, 1),
    ('cash.atm', 'cash', 1, 'برداشت از خودپرداز', 'ATM withdrawal', NULL, 'atm', 'ink', 'expense', 58, 1),
    ('transfer.internal', 'transfer', 1, 'انتقال بین حساب‌های خود', 'Between own accounts', NULL, 'sync_alt', 'stamp-teal', 'transfer', 59, 1),
    ('transfer.to_person', 'transfer', 1, 'انتقال به دیگران', 'To another person', NULL, 'person', 'stamp-teal', 'transfer', 60, 1),
    ('transfer.from_person', 'transfer', 1, 'دریافت از دیگران', 'From another person', NULL, 'person_add', 'stamp-teal', 'transfer', 61, 1),
    ('other.uncategorized', 'other', 1, 'دسته‌بندی‌نشده', 'Uncategorized', NULL, 'help', 'faded-ink', 'any', 62, 1);
