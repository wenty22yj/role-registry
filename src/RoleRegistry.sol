// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title RoleRegistry
/// @notice Bitmask role flags per account, flipped by a single admin.
/// @dev Role ids are bit positions in a uint256 mask, valid range 0..7.
contract RoleRegistry {
    /// @notice Number of role slots the registry understands.
    uint8 public constant ROLE_SLOTS = 8;

    /// @notice Mask covering every valid role slot.
    uint256 public constant FULL_MASK = (uint256(1) << ROLE_SLOTS) - 1;

    /// @notice Account allowed to grant and revoke flags.
    address public admin;

    /// @notice Accounts holding at least one flag right now.
    uint256 public holderCount;

    mapping(address => uint256) private _flags;

    /// @notice Emitted when a flag is set for an account.
    event RoleGranted(uint8 indexed role, address indexed account, address indexed sender);

    /// @notice Emitted when a flag is cleared for an account.
    event RoleRevoked(uint8 indexed role, address indexed account, address indexed sender);

    /// @notice Emitted when admin rights move to a new account.
    event AdminChanged(address indexed previousAdmin, address indexed newAdmin);

    /// @notice Emitted once per batch call with the net mask movement.
    event BatchApplied(address indexed account, uint256 added, uint256 removed, address indexed sender);

    error NotAdmin(address caller);
    error ZeroAddress();
    error UnknownRole(uint8 role);
    error AlreadyGranted(address account, uint8 role);
    error NotGranted(address account, uint8 role);

    modifier onlyAdmin() {
        if (msg.sender != admin) revert NotAdmin(msg.sender);
        _;
    }

    /// @param initialAdmin account that may flip flags from block zero.
    constructor(address initialAdmin) {
        if (initialAdmin == address(0)) revert ZeroAddress();
        admin = initialAdmin;
        emit AdminChanged(address(0), initialAdmin);
    }

    /// @notice Sets one flag on `account`.
    /// @param role slot id, 0..7.
    /// @param account recipient of the flag.
    function grant(uint8 role, address account) external onlyAdmin {
        _checkRole(role);
        if (account == address(0)) revert ZeroAddress();
        uint256 bit = uint256(1) << role;
        uint256 current = _flags[account];
        if ((current & bit) != 0) revert AlreadyGranted(account, role);
        if (current == 0) holderCount += 1;
        _flags[account] = current | bit;
        emit RoleGranted(role, account, msg.sender);
    }

    /// @notice Clears one flag on `account`.
    /// @param role slot id, 0..7.
    /// @param account holder losing the flag.
    function revoke(uint8 role, address account) external onlyAdmin {
        _checkRole(role);
        uint256 bit = uint256(1) << role;
        uint256 current = _flags[account];
        if ((current & bit) == 0) revert NotGranted(account, role);
        uint256 next = current & ~bit;
        if (next == 0) holderCount -= 1;
        _flags[account] = next;
        emit RoleRevoked(role, account, msg.sender);
    }

    /// @notice Sets several flags on one account in a single transaction.
    /// @dev Reverts on the first slot that is already set; nothing is partially applied.
    function grantMany(uint8[] calldata roles, address account) external onlyAdmin {
        if (account == address(0)) revert ZeroAddress();
        uint256 current = _flags[account];
        uint256 added;
        for (uint256 i = 0; i < roles.length; i++) {
            uint8 role = roles[i];
            _checkRole(role);
            uint256 bit = uint256(1) << role;
            if ((current & bit) != 0) revert AlreadyGranted(account, role);
            current |= bit;
            added |= bit;
            emit RoleGranted(role, account, msg.sender);
        }
        if (current != 0 && _flags[account] == 0) holderCount += 1;
        _flags[account] = current;
        emit BatchApplied(account, added, 0, msg.sender);
    }

    /// @notice Clears several flags on one account.
    /// @dev Reverts on the first slot that is not set.
    function revokeMany(uint8[] calldata roles, address account) external onlyAdmin {
        uint256 current = _flags[account];
        uint256 removed;
        for (uint256 i = 0; i < roles.length; i++) {
            uint8 role = roles[i];
            _checkRole(role);
            uint256 bit = uint256(1) << role;
            if ((current & bit) == 0) revert NotGranted(account, role);
            current &= ~bit;
            removed |= bit;
            emit RoleRevoked(role, account, msg.sender);
        }
        if (_flags[account] != 0 && current == 0) holderCount -= 1;
        _flags[account] = current;
        emit BatchApplied(account, 0, removed, msg.sender);
    }

    /// @notice Sets one flag across several accounts.
    /// @dev Useful when onboarding a whole log shipper fleet at once.
    function grantToMany(address[] calldata accounts, uint8 role) external onlyAdmin {
        _checkRole(role);
        uint256 bit = uint256(1) << role;
        for (uint256 i = 0; i < accounts.length; i++) {
            address account = accounts[i];
            if (account == address(0)) revert ZeroAddress();
            uint256 current = _flags[account];
            if ((current & bit) != 0) revert AlreadyGranted(account, role);
            if (current == 0) holderCount += 1;
            _flags[account] = current | bit;
            emit RoleGranted(role, account, msg.sender);
        }
    }

    /// @notice Moves admin rights to `nextAdmin`.
    /// @dev Single step on purpose; the caller keeps control until this lands.
    function setAdmin(address nextAdmin) external onlyAdmin {
        if (nextAdmin == address(0)) revert ZeroAddress();
        emit AdminChanged(admin, nextAdmin);
        admin = nextAdmin;
    }

    /// @notice Raw flag mask of `account`.
    function flagsOf(address account) external view returns (uint256) {
        return _flags[account];
    }

    /// @notice True when `account` holds `role`.
    function hasRole(address account, uint8 role) public view returns (bool) {
        _checkRole(role);
        return (_flags[account] & (uint256(1) << role)) != 0;
    }

    /// @notice True when `account` holds at least one flag.
    function hasAny(address account) external view returns (bool) {
        return _flags[account] != 0;
    }

    /// @notice True when `account` holds every role in `roles`.
    function hasAll(address account, uint8[] calldata roles) external view returns (bool) {
        uint256 mask;
        for (uint256 i = 0; i < roles.length; i++) {
            _checkRole(roles[i]);
            mask |= uint256(1) << roles[i];
        }
        return (_flags[account] & mask) == mask;
    }

    /// @notice Label for a role id, used by off-chain tooling.
    function roleName(uint8 role) external pure returns (string memory) {
        _checkRole(role);
        if (role == 0) return "viewer";
        if (role == 1) return "shipper";
        if (role == 2) return "rotator";
        if (role == 3) return "auditor";
        if (role == 4) return "operator";
        if (role == 5) return "publisher";
        if (role == 6) return "guardian";
        return "admin";
    }

    function _checkRole(uint8 role) private pure {
        if (role >= ROLE_SLOTS) revert UnknownRole(role);
    }
}
