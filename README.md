# Assignment: State Management

## 1. Scrollable Widget

- Create a widget that allows scrolling in any direction you prefer.
- Inside this widget, include:
  1. A list of Fibonacci numbers, ensuring it contains at least the first 40 Fibonacci numbers.

## 2. Display Widget

- Each Fibonacci number in the list should be displayed alongside:
  - The number itself (e.g., 0, 1, 1, 2, 3, 5, ...).
  - A symbol or icon representing the type associated with that Fibonacci number (e.g., square, cross, circle).

## 3. Tap Functionality

- Implement tap functionality for the numbers displayed in the widget:
  - When a number is tapped:
    - Display a BottomSheet containing a list of items, filtered to show only items with the same type as the tapped Fibonacci number.
    - Each item in the BottomSheet should be tappable.
    - When an item is tapped:
      - Remove the item from the BottomSheet and add it back to the main list.
      - Close the BottomSheet.
      - Highlight the item that was just added back in the main list.
      - Scroll to the highlighted item.

##

**_Bonus if you complete this without third-party libraries._**

# Examples (GIFs may take some time to load)

## Example: Displaying the Fibonacci list

![](display_list_of_fib.gif)

## Example: Adding an item of the same type

![](add_same_type.gif)

## Example: Scrolling to the highlighted item when showing the modal

![](scroll_to_highlighted.gif)

## Example: What happens when the BottomSheet is closed

![](pop_bottom_sheet.gif)
