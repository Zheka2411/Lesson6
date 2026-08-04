// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

/// @title GrandmaGift
/// @notice Бабуся вносить ETH на депозит, сума ділиться порівну між онуками.
/// Кожен онук може забрати свою частку в день народження або будь-коли після нього.
contract GrandmaGift {
    address public grandma;

    struct Grandchild {
        bool registered;
        uint256 birthday; // unix timestamp дня народження у прийдешньому році
        bool withdrawn;
    }

    mapping(address => Grandchild) public grandchildren;
    address[] public grandchildList;

    uint256 public giftPerGrandchild; // фіксується один раз при внесенні подарунку
    bool public giftDeposited;

    event GrandchildAdded(address indexed grandchild, uint256 birthday);
    event GiftDeposited(uint256 totalAmount, uint256 grandchildCount, uint256 giftPerGrandchild);
    event GiftWithdrawn(address indexed grandchild, uint256 amount);

    modifier onlyGrandma() {
        require(msg.sender == grandma, unicode"Тільки бабуся може виконати цю дію");
        _;
    }

    constructor() {
        grandma = msg.sender;
    }

    /// @notice Бабуся додає онука та вказує дату його дня народження в наступному році
    /// @param birthday unix-час дня народження онука
    function addGrandchild(address grandchildAddress, uint256 birthday) external onlyGrandma {
        require(!giftDeposited, unicode"Подарунок вже розподілено, додавати онуків більше не можна");
        require(!grandchildren[grandchildAddress].registered, unicode"Цей онук вже доданий");

        grandchildren[grandchildAddress] = Grandchild({
            registered: true,
            birthday: birthday,
            withdrawn: false
        });
        grandchildList.push(grandchildAddress);

        emit GrandchildAdded(grandchildAddress, birthday);
    }

    /// @notice Бабуся вносить суму подарунку, яка ділиться порівну між усіма зареєстрованими онуками.
    /// Викликається один раз, поки бабуся не забула :)
    function depositGift() external payable onlyGrandma {
        require(!giftDeposited, unicode"Подарунок вже було внесено раніше");
        require(grandchildList.length > 0, unicode"Спочатку додайте хоча б одного онука");
        require(msg.value > 0, unicode"Сума подарунку має бути більшою за нуль");

        giftPerGrandchild = msg.value / grandchildList.length;
        giftDeposited = true;

        emit GiftDeposited(msg.value, grandchildList.length, giftPerGrandchild);
    }

    /// @notice Онук забирає свою частку подарунку. Доступно від дати дня народження і будь-коли пізніше
    function withdrawGift() external {
        Grandchild storage g = grandchildren[msg.sender];
        require(g.registered, unicode"Ви не зареєстровані як онук у цьому контракті");
        require(giftDeposited, unicode"Бабуся ще не внесла подарунок");
        require(block.timestamp >= g.birthday, unicode"Ще не настав ваш день народження");
        require(!g.withdrawn, unicode"Ви вже забрали свій подарунок");

        g.withdrawn = true;
        payable(msg.sender).transfer(giftPerGrandchild);

        emit GiftWithdrawn(msg.sender, giftPerGrandchild);
    }

    /// @notice Скільки онуків зареєстровано
    function getGrandchildCount() external view returns (uint256) {
        return grandchildList.length;
    }
}
