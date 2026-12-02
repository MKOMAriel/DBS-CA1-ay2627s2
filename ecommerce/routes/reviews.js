const router = require("express").Router();
const { verifyToken } = require("../middleware/auth");
const { createReview } = require("../controllers/reviewController");
router.post("/create", verifyToken, createReview);
module.exports = router;
