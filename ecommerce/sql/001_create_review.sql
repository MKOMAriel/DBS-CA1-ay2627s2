-- Run once on the existing ecommerce database. Preserves all supplied tables.
BEGIN;
CREATE TABLE public.review (
    id SERIAL PRIMARY KEY,
    member_id INTEGER NOT NULL REFERENCES public.member(id),
    product_id INTEGER NOT NULL REFERENCES public.product(id),
    rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_text TEXT NOT NULL CHECK (length(btrim(review_text)) > 0),
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Assumption: repeat reviews are allowed; the brief does not specify a limit.
CREATE FUNCTION public.create_review(
    p_member_id INTEGER, p_product_id INTEGER, p_rating INTEGER, p_review_text TEXT
) RETURNS SETOF public.review LANGUAGE plpgsql AS $$
BEGIN
    IF p_member_id IS NULL OR NOT EXISTS (SELECT 1 FROM public.member WHERE id = p_member_id) THEN
        RAISE EXCEPTION 'Member does not exist.' USING ERRCODE = 'P0001';
    END IF;
    IF p_product_id IS NULL OR NOT EXISTS (SELECT 1 FROM public.product WHERE id = p_product_id) THEN
        RAISE EXCEPTION 'Product does not exist.' USING ERRCODE = 'P0001';
    END IF;
    IF p_rating IS NULL OR p_rating NOT BETWEEN 1 AND 5 THEN
        RAISE EXCEPTION 'Rating must be an integer from 1 to 5.' USING ERRCODE = 'P0001';
    END IF;
    IF p_review_text IS NULL OR length(btrim(p_review_text)) = 0 THEN
        RAISE EXCEPTION 'Review text is required.' USING ERRCODE = 'P0001';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM public.sale_order so
        JOIN public.sale_order_item soi ON soi.sale_order_id = so.id
        WHERE so.member_id = p_member_id AND soi.product_id = p_product_id
          AND so.status = 'COMPLETED'
    ) THEN
        RAISE EXCEPTION 'You can only review products from your completed orders.' USING ERRCODE = 'P0001';
    END IF;
    RETURN QUERY INSERT INTO public.review (member_id, product_id, rating, review_text)
        VALUES (p_member_id, p_product_id, p_rating, btrim(p_review_text)) RETURNING *;
END;
$$;
COMMIT;
