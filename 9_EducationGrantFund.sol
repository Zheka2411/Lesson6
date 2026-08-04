// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

/// @title EducationGrantFund
/// @notice Фонд освітніх грантів: учасники вносять кошти на навчання студента,
/// власник контракту підтверджує досягнення освітньої мети, після чого кошти можна отримати
contract EducationGrantFund {
    address public owner;

    enum GrantStatus { Accumulating, GoalConfirmed, Frozen, Withdrawn }

    struct Grant {
        uint256 balance;
        GrantStatus status;
        uint256 confirmedAt; // час підтвердження досягнення мети (для можливої залежності від часу)
    }

    mapping(address => Grant) public grants; // студент => грант

    event FundsContributed(address indexed student, address indexed contributor, uint256 amount);
    event GoalConfirmed(address indexed student, uint256 timestamp);
    event FundsFrozen(address indexed student, string reason);
    event FundsUnfrozen(address indexed student);
    event GrantWithdrawn(address indexed student, uint256 amount);

    modifier onlyOwner() {
        require(msg.sender == owner, unicode"Тільки власник контракту може виконати цю дію");
        _;
    }

    constructor() {
        owner = msg.sender;
    }

    /// @notice Внести кошти на накопичення гранту для конкретного студента.
    /// Може викликатись самим студентом, батьками чи будь-ким, хто хоче підтримати навчання
    function contribute(address student) external payable {
        require(msg.value > 0, unicode"Сума внеску має бути більшою за нуль");
        require(grants[student].status != GrantStatus.Withdrawn, unicode"Грант цього студента вже виплачено повністю");

        grants[student].balance += msg.value;

        emit FundsContributed(student, msg.sender, msg.value);
    }

    /// @notice Власник підтверджує, що студент досяг освітньої мети (вступ, завершення курсу тощо)
    function confirmGoalCompletion(address student) external onlyOwner {
        Grant storage g = grants[student];
        require(g.balance > 0, unicode"У студента немає накопичених коштів");
        require(g.status != GrantStatus.Withdrawn, unicode"Грант вже виплачено");

        g.status = GrantStatus.GoalConfirmed;
        g.confirmedAt = block.timestamp;

        emit GoalConfirmed(student, block.timestamp);
    }

    /// @notice Власник заморожує кошти студента, якщо умови гранту не виконано
    function freezeFunds(address student, string calldata reason) external onlyOwner {
        Grant storage g = grants[student];
        require(g.balance > 0, unicode"У студента немає накопичених коштів");
        require(g.status != GrantStatus.Withdrawn, unicode"Грант вже виплачено");

        g.status = GrantStatus.Frozen;

        emit FundsFrozen(student, reason);
    }

    /// @notice Власник розморожує кошти студента (наприклад, після виправлення ситуації)
    function unfreezeFunds(address student) external onlyOwner {
        Grant storage g = grants[student];
        require(g.status == GrantStatus.Frozen, unicode"Кошти студента не заморожені");

        g.status = GrantStatus.Accumulating;

        emit FundsUnfrozen(student);
    }

    /// @notice Студент забирає грант, якщо мету підтверджено і кошти не заморожені
    function withdrawGrant() external {
        Grant storage g = grants[msg.sender];
        require(g.status == GrantStatus.GoalConfirmed, unicode"Грант ще не підтверджено або заморожено");
        require(g.balance > 0, unicode"Немає коштів для зняття");

        uint256 amount = g.balance;
        g.balance = 0;
        g.status = GrantStatus.Withdrawn;

        payable(msg.sender).transfer(amount);

        emit GrantWithdrawn(msg.sender, amount);
    }

    /// @notice Переглянути стан гранту студента
    function getGrantInfo(address student) external view returns (uint256 balance, GrantStatus status, uint256 confirmedAt) {
        Grant memory g = grants[student];
        return (g.balance, g.status, g.confirmedAt);
    }
}
