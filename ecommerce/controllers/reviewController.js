const reviewModel = require("../models/reviewModel");

const createReview = async (req, res) => {
  const { productId, rating, reviewText } = req.body || {};
  try {
    // Use the verified JWT identity, never a member ID supplied by the client.
    const review = await reviewModel.createReview(req.user.id, productId, rating, reviewText);
    return res.status(201).json({ success: true, message: "Review created successfully.", review });
  } catch (err) {
    if (err.code === "P0001") {
      return res.status(400).json({ success: false, message: err.message });
    }
    if (["22P02", "22003"].includes(err.code)) {
      return res.status(400).json({ success: false, message: "Product ID and rating must be valid integers." });
    }
    console.error(err);
    return res.status(500).json({ success: false, message: "Unable to create review. Please try again." });
  }
};
module.exports = { createReview };
