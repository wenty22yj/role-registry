// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title RoleRegistry
/// @notice First cut: an admin flips bit flags per account.
contract RoleRegistry {
    address public admin;

    mapping(address => uint256) private _flags;

    constructor(address initialAdmin) {
        admin = initialAdmin;
    }

    function grant(uint8 role, address account) external {
        require(msg.sender == admin, "not admin");
        _flags[account] |= uint256(1) << role;
    }

    function revoke(uint8 role, address account) external {
        require(msg.sender == admin, "not admin");
        _flags[account] &= ~(uint256(1) << role);
    }

    function hasRole(address account, uint8 role) external view returns (bool) {
        return (_flags[account] & (uint256(1) << role)) != 0;
    }
}
