# new feature 1

# Development Prompt: Moments-Based Prediction & Reward System for Bharat Yatra

## 1. Feature Overview

I want to introduce a **Prediction & Reward System** inside the existing **Moments tab** of the Bharat Yatra application.

This feature should work similarly to WhatsApp Polls, but with an additional prediction-based competition and reward mechanism.

Users should be able to create or participate in prediction-based questions related to posts, videos, polls, and other activities within Moments.

The system should allow users to select an answer, participate with a specified entry amount, compete against other participants, and earn rewards based on their prediction results.

## 2. Integration with the Moments Tab

The entire feature must be integrated into the existing Moments section of Bharat Yatra.

Users should be able to encounter prediction activities alongside regular Moments posts.

There should be an option to create a prediction-based Moment, similar to creating a normal post or poll.

### Example:

A user uploads a video and creates a prediction question:

**Question: How many views will this video receive?**

Available options:
- Option A: 1,000–5,000 views
- Option B: 5,000–10,000 views
- Option C: 10,000–20,000 views

Users can select one of the available options and participate in the prediction.

The interface should resemble a familiar social media poll, with additional participation and reward functionality.

## 3. Prediction Creation System

Users should be able to create prediction activities with the following details:

- Prediction question.
- Multiple answer options (A, B, C, D, etc.).
- Participation amount.
- Maximum or unlimited participants.
- Prediction start time.
- Prediction closing time.
- Result declaration time.
- Associated Moment post, image, or video.

The creator should be able to specify the duration for which participation remains open.

## 4. Time-Based Participation and Automatic Locking

Every prediction activity must have a defined participation period.

The system should follow this lifecycle:

1. **Active:** Users can view the question, select an option, and participate.
2. **Locked:** Once the specified deadline is reached, participation automatically closes.
3. **Result Pending:** No further participation or option changes are allowed while the result is pending.
4. **Result Declared:** The final result is announced, and the winning positions are determined.
5. **Completed:** Rewards are calculated and credited to eligible winners.

After locking, users must not be able to:
- Submit new predictions.
- Change their selected options.
- Modify their participation amount.
- Enter the competition again.

The countdown timer should clearly display the remaining participation time.

## 5. Participation and Entry Amount

Users participate by selecting one of the available prediction options and contributing a specified amount.

For example:

- Total participants: 10.
- Entry amount per participant: ₹100.
- Total participation pool: ₹1,000.

The system should support different numbers of participants, whether 10, 1,000, 10,000, or more.

## 6. Winner Selection and Reward Distribution

Only three winners should be selected for each prediction activity.

The reward distribution will follow this structure:

| Position | Reward Multiplier | Example (₹100 Entry) |
|---|---:|---:|
| 1st Winner | 2x | ₹200 |
| 2nd Winner | 1.5x | ₹150 |
| 3rd Winner | 1x | ₹100 |
| Other Participants | No reward | ₹0 |

The system should determine the winners based on the correctness of their predictions and the predefined winner-selection rules.

If multiple participants select the correct answer, the system must apply a clearly defined ranking and tie-breaking mechanism.

## 7. Result Declaration

Once the result is officially available, the prediction creator or authorized system administrator should declare the result.

After declaration:

- The correct prediction option should be highlighted.
- The winning participants should be identified.
- First, second, and third positions should be displayed.
- The reward amounts should be calculated automatically.
- Eligible rewards should be credited to the winners' in-app wallets.

The result should remain visible in the completed Moment for transparency.

## 8. In-App Wallet: Points and Coins

Winning rewards should not initially appear as directly withdrawable cash.

Instead, rewards should be credited to the user's in-app wallet in the form of **Points or Coins**.

### Example:

A user participates with ₹100 and wins first place.

Their reward is ₹200.

The system credits the equivalent reward as points or coins into their Bharat Yatra wallet.

The wallet should include:

- Available points and coins.
- Total earned rewards.
- Participation history.
- Winning history.
- Transaction history.
- Points-to-money conversion functionality.
- Eligible withdrawal balance.

## 9. Points-to-Money Conversion and Withdrawals

Users should have the option to convert eligible points or coins into real currency.

After conversion, the amount should appear in their withdrawable monetary balance.

Users should then be able to:

- Request a withdrawal.
- Select a supported withdrawal method.
- View withdrawal status.
- Track previous withdrawals.
- View successful and failed transactions.

The conversion rate, eligibility rules, minimum withdrawal amount, and applicable charges should be configurable.

## 10. User Interface and Experience

The feature should have a modern, clean, and intuitive interface consistent with Bharat Yatra's existing design system.

### Moments Prediction Card

Each prediction should appear as a card within the Moments feed.

The card should display:

- Creator's profile and name.
- Prediction question.
- Associated image or video.
- Available answer options.
- Entry amount.
- Number of participants.
- Remaining time.
- Participation status.
- Reward distribution.
- Join/Participate button.

### Prediction Status Labels

Each card should have a clear status:

- Active
- Locked
- Result Pending
- Result Declared
- Completed

The interface should dynamically update based on the prediction's current status.

## 11. Backend and Database Requirements

Implement the feature with proper backend architecture and database management.

The system should maintain:

- Prediction records.
- Prediction options.
- User participation records.
- Entry transactions.
- Prediction deadlines.
- Result declarations.
- Winner rankings.
- Reward calculations.
- Wallet balances.
- Coin/point transactions.
- Conversion records.
- Withdrawal requests.

All monetary and reward-related operations must be handled securely on the server side.

Prevent duplicate participation, unauthorized result modifications, balance manipulation, and duplicate reward credits.

Use atomic transactions and proper validation to maintain wallet consistency.

## 12. Important Business Rules

- Each prediction must have a defined participation deadline.
- Participation must automatically lock after the deadline.
- Users cannot modify predictions after locking.
- Results must be declared before rewards are distributed.
- Only three winning positions are available per prediction.
- Rewards must be calculated according to the configured payout rules.
- Every wallet transaction must have an auditable record.
- Users must be able to view their previous predictions and results.

## 13. Final Objective

The objective is to transform the Bharat Yatra Moments section into a more interactive social experience by introducing a time-based prediction and reward system.

Users should be able to discover prediction activities while scrolling through Moments, participate through familiar poll-style options, compete with other users, see results after the deadline, earn points or coins, and convert eligible rewards into withdrawable money.

**Important:** Before implementing real-money participation, prize distribution, coin conversion, or withdrawals, conduct a legal and regulatory review for India. The system should not launch real-money betting or wagering unless its specific structure is legally permitted. Design the architecture so that a compliant, non-monetary prediction mode can also operate independently.

---

**Development instruction:** First inspect the existing Bharat Yatra application architecture, Moments module, authentication, database schema, and wallet implementation (if available). Reuse existing components and conventions wherever possible. Do not create duplicate systems or break existing functionality. Implement this as an integrated feature rather than a separate application.
