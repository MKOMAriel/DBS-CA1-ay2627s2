-- Run on a disposable database AFTER CreateDbTable.sql and 001_create_review.sql.
-- All test records are rolled back; sequence counters may still advance.
BEGIN;
INSERT INTO public.member_role (id, name) VALUES (-9001, 'USER');
INSERT INTO public.member (id, username, email, dob, password, role, gender)
VALUES (-9001, 'review_test', 'review_test@example.test', '2000-01-01', 'unused', -9001, 'M');
INSERT INTO public.product (id, name, unit_price) VALUES (-9001, 'Eligible', 10), (-9002, 'Packing', 10), (-9003, 'Cancelled', 10);
INSERT INTO public.sale_order (id, member_id, order_datetime, status)
VALUES (-9001, -9001, CURRENT_TIMESTAMP, 'COMPLETED'), (-9002, -9001, CURRENT_TIMESTAMP, 'PACKING'), (-9003, -9001, CURRENT_TIMESTAMP, 'CANCELLED');
INSERT INTO public.sale_order_item (sale_order_id, product_id, quantity)
VALUES (-9001, -9001, 1), (-9002, -9002, 1), (-9003, -9003, 1);

DO $$
DECLARE r public.review; c RECORD; rejected BOOLEAN; n INTEGER;
BEGIN
    SELECT * INTO r FROM public.create_review(-9001, -9001, 5, '  Good bottle  ');
    IF r.id IS NULL OR r.review_text <> 'Good bottle' OR r.member_id <> -9001 OR r.rating <> 5 THEN
        RAISE EXCEPTION 'Valid review test failed';
    END IF;
    RAISE NOTICE 'PASS: completed purchase creates review and trims text';
    FOR c IN SELECT * FROM (VALUES
        (-9001, -9002, 5, 'Packing', 'You can only review products from your completed orders.'),
        (-9001, -9003, 5, 'Cancelled', 'You can only review products from your completed orders.'),
        (-9001, 999999, 5, 'Missing product', 'Product does not exist.'),
        (999999, -9001, 5, 'Missing member', 'Member does not exist.'),
        (-9001, -9001, 0, 'Bad rating', 'Rating must be an integer from 1 to 5.'),
        (-9001, -9001, 6, 'Bad rating', 'Rating must be an integer from 1 to 5.'),
        (-9001, -9001, NULL::integer, 'Missing rating', 'Rating must be an integer from 1 to 5.'),
        (-9001, -9001, 5, '   ', 'Review text is required.'),
        (-9001, -9001, 5, NULL::text, 'Review text is required.')
    ) AS cases(member_id, product_id, rating, review_text, expected)
    LOOP
        rejected := FALSE;
        BEGIN
            PERFORM public.create_review(c.member_id, c.product_id, c.rating, c.review_text);
        EXCEPTION WHEN SQLSTATE 'P0001' THEN
            IF SQLERRM <> c.expected THEN RAISE; END IF;
            rejected := TRUE;
        END;
        IF NOT rejected THEN RAISE EXCEPTION 'Expected rejection: %', c.expected; END IF;
        RAISE NOTICE 'PASS: %', c.expected;
    END LOOP;
    SELECT count(*) INTO n FROM public.review WHERE member_id = -9001;
    IF n <> 1 THEN RAISE EXCEPTION 'Rejected requests inserted data'; END IF;
END;
$$;
ROLLBACK;
