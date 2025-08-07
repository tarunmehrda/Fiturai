# Fiturai3 - Nutrition & Streak Tracking App

## Features

### 🍎 Nutrition Analysis
- Enter food items to get detailed nutrition information
- View calories, protein, fat, carbs, and other nutrients
- Add foods to your daily cart

### 🔥 Streak Tracking
- Track your daily nutrition logging streak
- View current streak count with fire emoji
- Streak increases when you add foods on consecutive days
- Streak resets if you miss a day

### 📊 Daily Nutrition Dashboard
- View today's total nutrition intake
- See all foods added today with their nutrition details
- Track protein, carbs, fat, and calories
- Beautiful card-based UI with icons

## How It Works

1. **Add Foods**: Use the Nutrition AI screen to enter food items
2. **Analyze**: Get detailed nutrition breakdown for your food
3. **Add to Cart**: Click "Add to Cart & Update Streak" to save the food
4. **Track Progress**: View your streak and daily nutrition in the Streak tab

## Data Storage

The app uses Firebase Firestore to store:
- User streaks in `streaks` collection
- Daily nutrition data in `userNutrition/{userId}/daily/{date}` collection
- Each day's data includes:
  - Total nutrition (calories, protein, fat, carbs)
  - List of foods added that day
  - Timestamp of when foods were added

## Navigation

- **Profile**: User profile and settings
- **Nutrition AI**: Add and analyze foods
- **Cart**: Placeholder for future cart functionality
- **Streak**: View streak and daily nutrition dashboard

## Technical Details

- Built with Flutter
- Uses Firebase Firestore for data persistence
- Real-time streak calculation
- Daily nutrition aggregation
- Modern UI with cards and icons
