# Mobile Assignment

You have up to 3 days to complete this assignment from the day you receive it.

## Objectives

This assignment aims to evaluate your skills in:

- Flutter application development.
- API requests and response handling.
- Code quality & maintainability.
- UI implementation across different screen sizes.

## Resources

API Document: https://developers.coinranking.com/api/documentation/coins

Endpoint (v.2):

- Get coins: `/v2/coins`
- Search coins: `/v2/coins?search={keyword}`
- Get coin detail: `/v2/coin/:uuid`

## Evaluation Criteria

- Dart as the primary language
- Uses the latest Flutter stable version
- Responsive UI (multi-screen size support)
- Clean, readable, and maintainable code
- Functional correctness (meets requirements)
- UI aligns closely with the given design
- You may choose any design pattern (e.g. MVVM, Clean Architecture, Layer Pattern)
- Preferred: state management with Bloc/Cubit (other approaches acceptable with justification)
- You may decide whether or not to use third-party libraries

## Tasks

Completing all tasks is great, but quality is valued over quantity.
Your performance will be assessed based on **which tasks are done and how well they are done.**

### 1. Coin List

- Fetch 10 coins per request, display as a list.
  - coin.icon
  - coin.symbol
  - coin.marketCap with 2 decimals and a suffix (trillion, billion, million).
  - coin.price
  - coin.change with 2 decimals. If the value is less than 0, show a red down arrow; otherwise, show a green up arrow.
- Support infinite scroll (fetch next 10 when reaching bottom).
- No need for a “Load more” button.

![](assignment_assets/01-1.png)

### 2. Coin Details

- Tap a coin to open details screen.
  - coin.icon
  - coin.name
  - coin.color
  - coin.symbol
  - coin.price
  - coin.marketCap with 2 decimals and a suffix (trillion, billion, million).
  - coin.description
  - coin.websiteUrl
- Show “Read more” button if website exists, otherwise hide it.
- Show “No description” when description is missing.

![](assignment_assets/02-1.png)

### 3. Loading & Error States

- Show loading indicator while fetching.
- Show loading at bottom when fetching next page.
- Show error UI with retry button if request fails.
- Retry should reload the failed request.

![](assignment_assets/03-1.png)
![](assignment_assets/03-2.png)

![](assignment_assets/03-3.png)
![](assignment_assets/03-4.png)

### 4. Pull to Refresh

- Pull down to reload all coin data.

![](assignment_assets/04-1.png)

### 5. Search Coins

- Search bar at the top of screen.
- Search by name (e.g., Bitcoin) or symbol (e.g., BTC).
- Debounce 1 second before triggering API call.
- Show empty state when no results.
- Clear button resets search.
- Disable pull-to-refresh while searching.
- Support pagination in search results.
- Keep search bar fixed at the top.

![](assignment_assets/05-1.png)
![](assignment_assets/05-2.png)

### 6. Top 3 Coins Section

- Display top 3 ranked coins in a separate section above the list.
- Exclude them from the main list.
- Hide this section when searching; show it again when search is cleared.

![](assignment_assets/06-1.png)

### 7. Invite Friends

- Insert a “Invite Friends” list item at positions: 5, 10, 20, 40, 80, 160, …
- Tapping opens share sheet with URL: https://www.7solutions.co.th/jobs
- This item should also appear in search results.

![](assignment_assets/07-1.png)

### 8. Internationalization

- Provide localization for English (en).
