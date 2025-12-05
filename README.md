# SecureNFT-v2 (Improved Version)
Contains the improved, more secure version of my original NFT contract.
It is updated for **OpenZeppelin v5**, follows modern Solidity security practices, more explicit architecture.
This version represents my current understanding of smart contract security/ best practices.

## Overview
- Improved ERC-721 NFT contract with stronger security
- Fixes several issues from the dissertation (v1) version
- Practical application of security improvements
- Updated to follow OpenZeppelin v5 conventions

## What changed from v1
| Issue | v1 Problem | v2 Solution  |  Why it matters |
|----------|----------|----------|----------|
| Checking if Tokens Exist | Used try-catch (gas-heavy) | Direct check if owner exists | Save gas, cleaner code |
| Missing Safety Checks | No validation for empty addresses/ strings | Added validation on inputs | Prevents minting to nowhere |
| Event Logging | Forgot to log when metadata was updated | Added events for everything | Need logs to track what happened on the blockchain |
| URI Memory Leak | When a token was burned, the URI stayed "used" forever | Free the URI when the token is burned | You can reuse metadata after burning |
| Accidental ETH | Contract could receive ETH by accident | Added code to reject ETH transfers | This isn't a payment contract, shouldn't accept money |
| Gas Optimisation | Some operations were inefficient | Used `unchecked` math where safe, better patterns | Lower gas fees |

## Features
- **ERC-721 standard:** Full NFT functionality with metadata support
- **Capped supply:** `MAX_SUPPLY = 5`
- **URI-based metadata:** Stores metadata URIs on-chain
- **URI recycling:** Burned tokens free up their URIs for reuse
- **Burn mechanism:** Tokens can be burned by owner/ approved address

## Security Features
- **Role based access control:** Separate admin/ minter roles using OpenZeppelin's `AccessControl`
- **Reentrancy Protection:** `ReentrancyGuard` used on all state-changing functions
- **Pausable:** Emergency stop mechanism for admin
- **Metadata freezing:** Permanently lock token metadata
- **URI Uniqueness:** Blocks duplicate metadata from being reused
- **ETH rejection:** Reverts accidental ETH transfers
