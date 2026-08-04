// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

/// @title EmergencyFund
/// @notice Фонд для екстрених ситуацій (напр. медичних потреб): учасники щомісяця вносять кошти,
/// виплата з фонду відбувається лише після підтвердження кількома учасниками
contract EmergencyFund {
    address public admin;
    uint256 public requiredApprovals;

    struct Member {
        bool isMember;
        uint256 totalContributed;
        uint256 lastContributionTime;
    }

    struct EmergencyRequest {
        address requester;
        uint256 amount;
        string reason;
        uint256 approvalCount;
        bool executed;
    }

    mapping(address => Member) public members;
    address[] public memberList;

    EmergencyRequest[] public requests;
    // requestId => voter => чи підтвердив
    mapping(uint256 => mapping(address => bool)) public hasApproved;

    event MemberAdded(address indexed member);
    event ContributionMade(address indexed member, uint256 amount);
    event EmergencyRequested(uint256 indexed requestId, address indexed requester, uint256 amount, string reason);
    event RequestApproved(uint256 indexed requestId, address indexed approver, uint256 currentApprovals);
    event RequestExecuted(uint256 indexed requestId, address indexed requester, uint256 amount);

    modifier onlyAdmin() {
        require(msg.sender == admin, unicode"Тільки адміністратор може виконати цю дію");
        _;
    }

    modifier onlyMember() {
        require(members[msg.sender].isMember, unicode"Тільки учасник фонду може виконати цю дію");
        _;
    }

    /// @param _requiredApprovals скільки учасників мають підтвердити запит перед виплатою
    constructor(uint256 _requiredApprovals) {
        require(_requiredApprovals > 0, unicode"Кількість підтверджень має бути більшою за нуль");
        admin = msg.sender;
        requiredApprovals = _requiredApprovals;

        // Адміністратор автоматично стає першим учасником (напр. голова родини)
        members[msg.sender] = Member({isMember: true, totalContributed: 0, lastContributionTime: 0});
        memberList.push(msg.sender);
        emit MemberAdded(msg.sender);
    }

    /// @notice Додати нового учасника фонду (наприклад, члена родини)
    function addMember(address newMember) external onlyAdmin {
        require(!members[newMember].isMember, unicode"Ця людина вже є учасником");
        members[newMember] = Member({isMember: true, totalContributed: 0, lastContributionTime: 0});
        memberList.push(newMember);
        emit MemberAdded(newMember);
    }

    /// @notice Щомісячний (або будь-коли) внесок учасника до накопичувального фонду
    function contribute() external payable onlyMember {
        require(msg.value > 0, unicode"Сума внеску має бути більшою за нуль");

        Member storage m = members[msg.sender];
        m.totalContributed += msg.value;
        m.lastContributionTime = block.timestamp;

        emit ContributionMade(msg.sender, msg.value);
    }

    /// @notice Учасник створює запит на виплату коштів у екстреній ситуації
    function requestEmergencyWithdrawal(uint256 amount, string calldata reason) external onlyMember {
        require(amount > 0, unicode"Сума запиту має бути більшою за нуль");
        require(amount <= address(this).balance, unicode"Запитувана сума перевищує баланс фонду");

        requests.push(EmergencyRequest({
            requester: msg.sender,
            amount: amount,
            reason: reason,
            approvalCount: 0,
            executed: false
        }));

        emit EmergencyRequested(requests.length - 1, msg.sender, amount, reason);
    }

    /// @notice Інший учасник (чи стороння підтверджена особа зі списку учасників) підтверджує запит
    function approveRequest(uint256 requestId) external onlyMember {
        require(requestId < requests.length, unicode"Такого запиту не існує");
        EmergencyRequest storage r = requests[requestId];
        require(!r.executed, unicode"Запит вже виконано");
        require(!hasApproved[requestId][msg.sender], unicode"Ви вже підтвердили цей запит");

        hasApproved[requestId][msg.sender] = true;
        r.approvalCount += 1;

        emit RequestApproved(requestId, msg.sender, r.approvalCount);

        // Якщо зібрано достатньо підтверджень — одразу виконуємо виплату
        if (r.approvalCount >= requiredApprovals) {
            _executeRequest(requestId);
        }
    }

    /// @dev Виконує виплату коштів отримувачу запиту
    function _executeRequest(uint256 requestId) internal {
        EmergencyRequest storage r = requests[requestId];
        require(!r.executed, unicode"Запит вже виконано");
        require(r.amount <= address(this).balance, unicode"Недостатньо коштів у фонді");

        r.executed = true;
        payable(r.requester).transfer(r.amount);

        emit RequestExecuted(requestId, r.requester, r.amount);
    }

    /// @notice Переглянути всі запити на виплату
    function getAllRequests() external view returns (EmergencyRequest[] memory) {
        return requests;
    }

    /// @notice Поточний баланс фонду
    function getFundBalance() external view returns (uint256) {
        return address(this).balance;
    }
}
