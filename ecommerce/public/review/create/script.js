document.addEventListener("DOMContentLoaded", async () => {
    const token = localStorage.getItem("token");
    if (!token) {
        window.location.href = "/auth/login";
        return;
    }
    const username = localStorage.getItem("username") || "User";
    document.getElementById("navUsername").textContent = username;
    const form = document.getElementById("reviewForm");
    const products = document.getElementById("productId");
    const button = document.getElementById("submitReview");
    const message = document.getElementById("message");
    const show = (text, state) => {
        message.textContent = text;
        message.dataset.state = state;
    };
    const request = async (url, options = {}) => {
        const response = await fetch(url, {
            ...options,
            headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}` },
        });
        if (response.status === 401 || response.status === 403) {
            localStorage.removeItem("token");
            window.location.href = "/auth/login";
            throw new Error("Please log in again.");
        }
        const data = await response.json();
        if (!response.ok || !data.success) throw new Error(data.message || "Request failed.");
        return data;
    };
    form.addEventListener("submit", async (event) => {
        event.preventDefault();
        button.disabled = true;
        show("Submitting review...", "pending");
        try {
            const data = await request("/api/review/create", {
                method: "POST",
                body: JSON.stringify({ productId: products.value, rating: document.getElementById("rating").value, reviewText: document.getElementById("reviewText").value }),
            });
            show(`Review #${data.review.id} created successfully.`, "success");
            document.getElementById("reviewText").value = "";
            document.getElementById("rating").value = "";
        } catch (err) {
            show(err.message || "Unable to connect to the server.", "error");
        } finally {
            button.disabled = false;
        }
    });
    try {
        const data = await request("/api/product/retrieve/all");
        products.replaceChildren(new Option("Choose a product", ""));
        for (const product of data.products) products.add(new Option(product.name, product.id));
        const selected = localStorage.getItem("selectedProductId");
        if (data.products.some((p) => String(p.id) === selected)) products.value = selected;
        products.disabled = false;
        button.disabled = data.products.length === 0;
        if (!data.products.length) show("No products are available to review.", "error");
    } catch (err) {
        show(err.message || "Unable to load products. Refresh to try again.", "error");
    }
});
