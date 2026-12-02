const { query } = require("../config/database");

const createReview = async (memberId, productId, rating, reviewText) => {
  const result = await query(
    "SELECT * FROM public.create_review($1::integer, $2::integer, $3::integer, $4::text)",
    [memberId, productId, rating, reviewText]
  );
  return result.rows[0];
};
module.exports = { createReview };
