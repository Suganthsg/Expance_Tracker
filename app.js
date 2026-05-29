const express = require("express");
const mongoose = require("mongoose");
const cors = require("cors");
const bodyParser = require("body-parser");
const nodemailer = require("nodemailer");
const crypto = require("crypto");

// Initialize Express App
const app = express();
app.use(cors());
app.use(bodyParser.json());

// MongoDB Connection
mongoose.connect("mongodb://localhost:27017/expensifyDB", {
  useNewUrlParser: true,
  useUnifiedTopology: true,
});

const db = mongoose.connection;
db.on("error", console.error.bind(console, "MongoDB connection error:"));
db.once("open", () => console.log("Connected to MongoDB"));

/* ----------------- NODEMAILER SETUP ----------------- */
const transporter = nodemailer.createTransport({
  service: "gmail", // Replace with your email service
  auth: {
    user: process.env.EMAIL_USER || "rancher.akenterprise@gmail.com", // Use environment variables in production
    pass: process.env.EMAIL_PASS || "ddgm yfjv nzzd axjd", // Use app-specific password for Gmail
  },
});

// Function to send OTP email
const sendOtpEmail = async (email, otp, name) => {
  const mailOptions = {
    from: process.env.EMAIL_USER || "rancher.akenterprise@gmail.com",
    to: email,
    subject: "Expensify - Your OTP for Account Verification",
    html: `
      <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px; border: 1px solid #e0e0e0; border-radius: 5px;">
        <div style="text-align: center; padding: 10px 0; background-color: #1565C0; color: white; border-radius: 5px 5px 0 0;">
          <h2>Expensify</h2>
        </div>
        <div style="padding: 20px; text-align: center;">
          <h3>Hello ${name || "User"},</h3>
          <p>Thank you for signing up with Expensify. Please use the following OTP to verify your account:</p>
          <div style="background-color: #f0f0f0; padding: 15px; font-size: 24px; letter-spacing: 5px; font-weight: bold; margin: 20px 0; border-radius: 5px;">
            ${otp}
          </div>
          <p>This OTP is valid for 15 minutes.</p>
          <p>If you didn't request this OTP, please ignore this email.</p>
        </div>
        <div style="text-align: center; padding: 10px; background-color: #f5f5f5; border-radius: 0 0 5px 5px; font-size: 12px; color: #666;">
          <p>© ${new Date().getFullYear()} Expensify. All rights reserved.</p>
        </div>
      </div>
    `,
  };

  return transporter.sendMail(mailOptions);
};

/* ----------------- SCHEMAS ----------------- */

// User Schema - Expanded with OTP fields
const userSchema = new mongoose.Schema({
  name: { type: String, required: true },
  email: { type: String, required: true, unique: true },
  password: { type: String, required: false }, // Not required during OTP verification
  otp: { type: String },
  otpExpires: { type: Date },
  isVerified: { type: Boolean, default: false },
  createdAt: { type: Date, default: Date.now },
});

const User = mongoose.model("User", userSchema);

// Expense Schema
const expenseSchema = new mongoose.Schema({
  amount: { type: Number, required: true },
  category: { type: String, required: true },
  userEmail: { type: String, required: true },
  date: { type: Date, default: Date.now },
});
const Expense = mongoose.model("Expense", expenseSchema);

// Goal Schema
const goalSchema = new mongoose.Schema({
  title: { type: String, required: true },
  goalAmount: { type: Number, required: true },
  savedAmount: { type: Number, default: 0 },
  userEmail: { type: String, required: true },
  createdAt: { type: Date, default: Date.now },
  updatedAt: { type: Date, default: Date.now },
});
const Goal = mongoose.model("Goal", goalSchema);

// Subscription Schema
const subscriptionSchema = new mongoose.Schema({
  username: { type: String, required: true },
  name: { type: String, required: true },
  amount: { type: Number, required: true },
  date: { type: String, required: true },
  phone: { type: String, required: true },
});
const Subscription = mongoose.model("Subscription", subscriptionSchema);

/* ----------------- OTP FUNCTIONS ----------------- */

// Generate a random OTP
const generateOTP = () => {
  // Generate 6-digit OTP
  return Math.floor(100000 + Math.random() * 900000).toString();
};

/* ----------------- ROUTES ----------------- */

// Send OTP for verification
app.post("/send-otp", async (req, res) => {
  const { email, name } = req.body;

  if (!email) {
    return res.status(400).json({ message: "Email is required" });
  }

  try {
    // Check if user already exists and is verified
    const existingUser = await User.findOne({ email });
    if (existingUser && existingUser.isVerified) {
      return res
        .status(400)
        .json({ message: "User already exists and is verified" });
    }

    // Generate OTP
    const otp = generateOTP();
    const otpExpires = new Date(Date.now() + 15 * 60 * 1000); // OTP valid for 15 minutes

    // Save or update user with OTP
    if (existingUser) {
      // Update existing unverified user
      existingUser.otp = otp;
      existingUser.otpExpires = otpExpires;
      existingUser.name = name || existingUser.name;
      await existingUser.save();
    } else {
      // Create new user with OTP
      const newUser = new User({
        name,
        email,
        otp,
        otpExpires,
      });
      await newUser.save();
    }

    // Send OTP via email
    await sendOtpEmail(email, otp, name);

    res.status(200).json({ message: "OTP sent successfully" });
  } catch (err) {
    console.error("Send OTP Error:", err);
    res.status(500).json({ message: "Failed to send OTP", error: err.message });
  }
});

// Verify OTP and complete signup
app.post("/signup", async (req, res) => {
  const { email, otp, password, name } = req.body;

  if (!email || !otp || !password) {
    return res.status(400).json({ message: "All fields are required" });
  }

  try {
    // Find user with the provided email
    const user = await User.findOne({ email });
    if (!user) {
      return res
        .status(400)
        .json({ message: "User not found. Please request a new OTP." });
    }

    // Check if OTP is valid and not expired
    if (user.otp !== otp) {
      return res.status(400).json({ message: "Invalid OTP" });
    }

    if (user.otpExpires < new Date()) {
      return res
        .status(400)
        .json({ message: "OTP has expired. Please request a new one." });
    }

    // Mark user as verified and set password
    user.isVerified = true;
    user.password = password; // In production, hash this password
    user.otp = undefined; // Clear the OTP
    user.otpExpires = undefined;
    if (name) user.name = name; // Update name if provided

    await user.save();

    res
      .status(201)
      .json({ message: "User verified and registered successfully" });
  } catch (err) {
    console.error("Signup Error:", err);
    res.status(500).json({ message: "Server error", error: err.message });
  }
});

// Login User (updated to check verification)
app.post("/login", async (req, res) => {
  const { email, password } = req.body;

  try {
    const user = await User.findOne({ email });
    if (!user) {
      return res.status(400).json({ message: "Invalid email or password" });
    }

    if (!user.isVerified) {
      return res
        .status(400)
        .json({ message: "Please verify your account first" });
    }

    if (user.password !== password) {
      return res.status(400).json({ message: "Invalid email or password" });
    }

    res.status(200).json({
      message: "Login successful",
      user: { email: user.email, name: user.name },
    });
  } catch (err) {
    res.status(500).json({ message: "Server error", error: err.message });
  }
});

// Add Expense
app.post("/add-expense", async (req, res) => {
  const { amount, category, userEmail } = req.body;

  if (!amount || !category || !userEmail) {
    return res.status(400).json({ message: "All fields are required" });
  }

  try {
    const newExpense = new Expense({ amount, category, userEmail });
    await newExpense.save();
    res.status(201).json({ message: "Expense added successfully" });
  } catch (err) {
    res
      .status(500)
      .json({ message: "Failed to add expense", error: err.message });
  }
});

// Get All Expenses for a User
app.get("/expenses/:email", async (req, res) => {
  try {
    const expenses = await Expense.find({ userEmail: req.params.email });
    res.status(200).json(expenses);
  } catch (err) {
    res
      .status(500)
      .json({ message: "Failed to fetch expenses", error: err.message });
  }
});

// Add Goal
app.post("/add-goal", async (req, res) => {
  const { title, goalAmount, savedAmount, userEmail } = req.body;

  if (!title || !goalAmount || !userEmail) {
    return res.status(400).json({ message: "Missing required fields" });
  }

  try {
    const newGoal = new Goal({
      title,
      goalAmount,
      savedAmount: savedAmount || 0,
      userEmail,
    });
    await newGoal.save();
    res.status(201).json({ message: "Goal added successfully", goal: newGoal });
  } catch (err) {
    res.status(500).json({ message: "Failed to add goal", error: err.message });
  }
});

// Get Goals for a User
app.get("/goals/:email", async (req, res) => {
  try {
    const goals = await Goal.find({ userEmail: req.params.email });
    res.status(200).json(goals);
  } catch (err) {
    res
      .status(500)
      .json({ message: "Failed to fetch goals", error: err.message });
  }
});

// Add Subscription
app.post("/add-subscription", async (req, res) => {
  const { username, name, amount, date, phone } = req.body;

  if (!username || !name || !amount || !date || !phone) {
    return res.status(400).json({ message: "All fields are required" });
  }

  try {
    const newSubscription = new Subscription({
      username,
      name,
      amount,
      date,
      phone,
    });
    await newSubscription.save();
    res.status(201).json({ message: "Subscription added successfully" });
  } catch (err) {
    res
      .status(500)
      .json({ message: "Failed to add subscription", error: err.message });
  }
});

/* ----------------- PASSWORD RESET FUNCTIONALITY ----------------- */

// Request password reset
app.post("/forgot-password", async (req, res) => {
  const { email } = req.body;

  if (!email) {
    return res.status(400).json({ message: "Email is required" });
  }

  try {
    const user = await User.findOne({ email });
    if (!user) {
      return res.status(400).json({ message: "User not found" });
    }

    const otp = generateOTP();
    const otpExpires = new Date(Date.now() + 15 * 60 * 1000);

    user.otp = otp;
    user.otpExpires = otpExpires;
    await user.save();

    await transporter.sendMail({
      from: "rancher.akenterprise@gmail.com",
      to: email,
      subject: "Expensify - Password Reset OTP",
      html: `<h2>Your OTP is: ${otp}</h2>`
    });

    res.status(200).json({ message: "Password reset OTP sent successfully" });
  } catch (err) {
    res.status(500).json({ message: "Failed to send OTP" });
  }
});


// Reset password with OTP
app.post("/reset-password", async (req, res) => {
  const { email, otp, newPassword } = req.body;

  if (!email || !otp || !newPassword) {
    return res.status(400).json({ message: "All fields are required" });
  }

  try {
    // Find user with the provided email
    const user = await User.findOne({ email });
    if (!user) {
      return res.status(400).json({ message: "User not found" });
    }

    // Check if OTP is valid and not expired
    if (user.otp !== otp) {
      return res.status(400).json({ message: "Invalid OTP" });
    }

    if (user.otpExpires < new Date()) {
      return res
        .status(400)
        .json({ message: "OTP has expired. Please request a new one." });
    }

    // Update password and clear OTP
    user.password = newPassword; // In production, hash this password
    user.otp = undefined;
    user.otpExpires = undefined;
    await user.save();

    res.status(200).json({ message: "Password reset successfully" });
  } catch (err) {
    console.error("Reset Password Error:", err);
    res
      .status(500)
      .json({ message: "Failed to reset password", error: err.message });
  }
});

// Update Goal
app.put("/update-goal/:id", async (req, res) => {
  const { savedAmount } = req.body;
  const goalId = req.params.id;

  if (savedAmount === undefined) {
    return res.status(400).json({ message: "savedAmount is required" });
  }

  try {
    const updatedGoal = await Goal.findByIdAndUpdate(
      goalId,
      {
        savedAmount: savedAmount,
        updatedAt: new Date(),
      },
      { new: true }
    );

    if (!updatedGoal) {
      return res.status(404).json({ message: "Goal not found" });
    }

    res.status(200).json({
      message: "Goal updated successfully",
      goal: updatedGoal,
    });
  } catch (err) {
    res.status(500).json({
      message: "Failed to update goal",
      error: err.message,
    });
  }
});

// Delete Goal
app.delete("/delete-goal/:id", async (req, res) => {
  const goalId = req.params.id;

  try {
    const deletedGoal = await Goal.findByIdAndDelete(goalId);

    if (!deletedGoal) {
      return res.status(404).json({ message: "Goal not found" });
    }

    res.status(200).json({
      message: "Goal deleted successfully",
      goal: deletedGoal,
    });
  } catch (err) {
    res.status(500).json({
      message: "Failed to delete goal",
      error: err.message,
    });
  }
});

/* ----------------- ADDITIONAL ROUTES FOR FLUTTER APP ----------------- */

// Get All Subscriptions for a User
app.get("/subscriptions/:username", async (req, res) => {
  try {
    const subscriptions = await Subscription.find({
      username: req.params.username,
    });
    res.status(200).json(subscriptions);
  } catch (err) {
    res.status(500).json({
      message: "Failed to fetch subscriptions",
      error: err.message,
    });
  }
});

// Update Subscription
app.put("/update-subscription/:id", async (req, res) => {
  const { name, amount, date, phone } = req.body;
  const subscriptionId = req.params.id;

  try {
    const updatedSubscription = await Subscription.findByIdAndUpdate(
      subscriptionId,
      { name, amount, date, phone },
      { new: true }
    );

    if (!updatedSubscription) {
      return res.status(404).json({ message: "Subscription not found" });
    }

    res.status(200).json({
      message: "Subscription updated successfully",
      subscription: updatedSubscription,
    });
  } catch (err) {
    res.status(500).json({
      message: "Failed to update subscription",
      error: err.message,
    });
  }
});

// Delete Subscription
app.delete("/delete-subscription/:id", async (req, res) => {
  const subscriptionId = req.params.id;

  try {
    const deletedSubscription = await Subscription.findByIdAndDelete(
      subscriptionId
    );

    if (!deletedSubscription) {
      return res.status(404).json({ message: "Subscription not found" });
    }

    res.status(200).json({
      message: "Subscription deleted successfully",
      subscription: deletedSubscription,
    });
  } catch (err) {
    res.status(500).json({
      message: "Failed to delete subscription",
      error: err.message,
    });
  }
});

// Update Expense
app.put("/update-expense/:id", async (req, res) => {
  const { amount, category } = req.body;
  const expenseId = req.params.id;

  try {
    const updatedExpense = await Expense.findByIdAndUpdate(
      expenseId,
      { amount, category, date: new Date() },
      { new: true }
    );

    if (!updatedExpense) {
      return res.status(404).json({ message: "Expense not found" });
    }

    res.status(200).json({
      message: "Expense updated successfully",
      expense: updatedExpense,
    });
  } catch (err) {
    res.status(500).json({
      message: "Failed to update expense",
      error: err.message,
    });
  }
});

// Delete Expense
app.delete("/delete-expense/:id", async (req, res) => {
  const expenseId = req.params.id;

  try {
    const deletedExpense = await Expense.findByIdAndDelete(expenseId);

    if (!deletedExpense) {
      return res.status(404).json({ message: "Expense not found" });
    }

    res.status(200).json({
      message: "Expense deleted successfully",
      expense: deletedExpense,
    });
  } catch (err) {
    res.status(500).json({
      message: "Failed to delete expense",
      error: err.message,
    });
  }
});

// Get User Profile/Details
app.get("/user/:email", async (req, res) => {
  try {
    const user = await User.findOne({ email: req.params.email }).select(
      "-password -otp -otpExpires"
    );
    if (!user) {
      return res.status(404).json({ message: "User not found" });
    }
    res.status(200).json(user);
  } catch (err) {
    res.status(500).json({
      message: "Failed to fetch user details",
      error: err.message,
    });
  }
});

// Get Dashboard Summary (expenses, goals, subscriptions count)
app.get("/dashboard/:email", async (req, res) => {
  try {
    const userEmail = req.params.email;

    // Get counts and totals
    const expenseCount = await Expense.countDocuments({ userEmail });
    const goalCount = await Goal.countDocuments({ userEmail });
    const subscriptionCount = await Subscription.countDocuments({
      username: userEmail,
    });

    // Get total expenses
    const totalExpenses = await Expense.aggregate([
      { $match: { userEmail } },
      { $group: { _id: null, total: { $sum: "$amount" } } },
    ]);

    // Get total goal amounts and saved amounts
    const goalStats = await Goal.aggregate([
      { $match: { userEmail } },
      {
        $group: {
          _id: null,
          totalGoalAmount: { $sum: "$goalAmount" },
          totalSavedAmount: { $sum: "$savedAmount" },
        },
      },
    ]);

    res.status(200).json({
      expenseCount,
      goalCount,
      subscriptionCount,
      totalExpenses: totalExpenses[0]?.total || 0,
      totalGoalAmount: goalStats[0]?.totalGoalAmount || 0,
      totalSavedAmount: goalStats[0]?.totalSavedAmount || 0,
    });
  } catch (err) {
    res.status(500).json({
      message: "Failed to fetch dashboard data",
      error: err.message,
    });
  }
});

// Health check endpoint
app.get("/health", (req, res) => {
  res.status(200).json({
    status: "OK",
    message: "Server is running",
    timestamp: new Date().toISOString(),
  });
});

// Configure CORS
app.use(
  cors({
    origin: "http://your-flutter-app-domain",
    methods: ["GET", "POST", "PUT", "DELETE"],
  })
);

/* ----------------- START SERVER ----------------- */
const PORT = process.env.PORT || 3000;
app.listen(PORT, () =>
  console.log(`Server running on http://localhost:${PORT}`)
);
