// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

/// @title ArrayLibrary
/// @notice Бібліотека функцій для пошуку, сортування та видалення елементів масиву uint256
library ArrayLibrary {

    /// @notice Пошук значення в масиві
    /// @return found чи знайдено значення
    /// @return index індекс значення (валідний лише якщо found == true)
    function indexOf(uint256[] storage arr, uint256 value) internal view returns (bool found, uint256 index) {
        for (uint256 i = 0; i < arr.length; i++) {
            if (arr[i] == value) {
                return (true, i);
            }
        }
        return (false, 0);
    }

    /// @notice Перевіряє, чи міститься значення в масиві
    function contains(uint256[] storage arr, uint256 value) internal view returns (bool) {
        (bool found, ) = indexOf(arr, value);
        return found;
    }

    /// @notice Сортування масиву за зростанням (bubble sort, "на місці" в storage)
    /// @dev Підходить для невеликих масивів через квадратичну складність O(n^2)
    function sort(uint256[] storage arr) internal {
        uint256 n = arr.length;
        for (uint256 i = 0; i < n; i++) {
            for (uint256 j = 0; j < n - i - 1; j++) {
                if (arr[j] > arr[j + 1]) {
                    (arr[j], arr[j + 1]) = (arr[j + 1], arr[j]);
                }
            }
        }
    }

    /// @notice Видалення елемента за індексом зі збереженням порядку решти елементів
    function removeAt(uint256[] storage arr, uint256 index) internal {
        require(index < arr.length, unicode"Індекс поза межами масиву");
        for (uint256 i = index; i < arr.length - 1; i++) {
            arr[i] = arr[i + 1];
        }
        arr.pop();
    }

    /// @notice Видалення першого входження значення (якщо є)
    /// @return removed чи було щось видалено
    function removeValue(uint256[] storage arr, uint256 value) internal returns (bool removed) {
        (bool found, uint256 index) = indexOf(arr, value);
        if (!found) {
            return false;
        }
        removeAt(arr, index);
        return true;
    }
}

/// @title ArrayUtils
/// @notice Контракт, що демонструє розширення можливостей масиву через "using for"
/// та бібліотеку ArrayLibrary
contract ArrayUtils {
    using ArrayLibrary for uint256[];

    uint256[] private numbers;

    event ElementAdded(uint256 value);
    event ElementRemoved(uint256 value, bool success);
    event ArraySorted();

    /// @notice Додати число до масиву
    function addElement(uint256 value) external {
        numbers.push(value);
        emit ElementAdded(value);
    }

    /// @notice Пошук значення в масиві (демонструє numbers.indexOf(...) завдяки using for)
    function findElement(uint256 value) external view returns (bool found, uint256 index) {
        return numbers.indexOf(value);
    }

    /// @notice Перевірити наявність значення
    function hasElement(uint256 value) external view returns (bool) {
        return numbers.contains(value);
    }

    /// @notice Відсортувати масив за зростанням
    function sortElements() external {
        numbers.sort();
        emit ArraySorted();
    }

    /// @notice Видалити значення з масиву (перше входження)
    function removeElement(uint256 value) external {
        bool success = numbers.removeValue(value);
        emit ElementRemoved(value, success);
    }

    /// @notice Видалити елемент за індексом
    function removeElementAt(uint256 index) external {
        numbers.removeAt(index);
    }

    /// @notice Отримати весь масив
    function getArray() external view returns (uint256[] memory) {
        return numbers;
    }
}
