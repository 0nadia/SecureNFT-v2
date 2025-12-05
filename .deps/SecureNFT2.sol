// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/security/Pausable.sol";

/// @title SecureNFT
/// @notice ERC-721 NFT contract with access control, metadata freezing, unique URI enforcement  
contract SecureNFT is ERC721URIStorage, AccessControl, ReentrancyGuard, Pausable {
    // Roles 

    /// @dev Minters can create tokens/ manage their metadata
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");

    // Supply management

    /// @dev Counter used for token IDs
    uint256 private tokenIdCounter;

    /// @notice Cap on total supply
    uint256 public constant MAX_SUPPLY = 5;

    // Metadata controls 

    /// @dev Once frozen, metadata cannot be changed
    mapping(uint256 => bool) public metadataFrozen;

    /// @dev Prevents same URI being used twice
    mapping(string => bool) private usedURIs;

    // Events 

    event TokenMinted(address indexed to, uint256 indexed tokenId, string uri);
    event TokenBurned(uint256 indexed tokenId);
    event MetadataFrozen(uint256 indexed tokenId);
    event MetadataUpdated(uint256 indexed tokenId, string oldURI, string newURI);
    event ContractPaused(address indexed admin);
    event ContractUnpaused(address indexed admin);

    // Constructor

    constructor() ERC721("SecureNFT", "SNFT") {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(MINTER_ROLE, msg.sender);
    }

    // Core functions 

    /// @notice Mint a new NFT with unique metadata URI
    /// @dev Requires MINTER_ROLE. Disabled when paused
    function mint(address to, string memory uri)
        external
        payable
        onlyRole(MINTER_ROLE)
        whenNotPaused
        nonReentrant
    {
        require(to != address(0), "Invalid recipient");
        require(tokenIdCounter < MAX_SUPPLY, "Max supply reached");
        require(bytes(uri).length > 0, "URI cannot be empty");
        require(!usedURIs[uri], "URI already used");

        uint256 tokenId = tokenIdCounter;

        // Mark URI as used, increment counter
        usedURIs[uri] = true;
        unchecked {
            tokenIdCounter++;
        }

        _safeMint(to, tokenId);
        _setTokenURI(tokenId, uri);

        emit TokenMinted(to, tokenId, uri);
    }

    /// @notice Freeze metadata 
    /// @dev Only callable by MINTER_ROLE + disabled when paused
    function freezeMetadata(uint256 tokenId)
        external
        onlyRole(MINTER_ROLE)
        whenNotPaused
        nonReentrant
    {
        require(_exists(tokenId), "Token does not exist");
        require(!metadataFrozen[tokenId], "Metadata already frozen");

        metadataFrozen[tokenId] = true;
        emit MetadataFrozen(tokenId);
    }

    /// @notice Update token URI (only if not frozen)
    /// @dev Old URI available for reuse
    function updateTokenURI(uint256 tokenId, string memory newURI)
        external
        onlyRole(MINTER_ROLE)
        whenNotPaused
        nonReentrant
    {
        require(_exists(tokenId), "Token does not exist");
        require(!metadataFrozen[tokenId], "Metadata is frozen");
        require(bytes(newURI).length > 0, "URI cannot be empty");
        require(!usedURIs[newURI], "URI already used");

        string memory oldURI = tokenURI(tokenId);

        // Free up the old URI for reuse
        usedURIs[oldURI] = false;

        // Set new URI and mark as used
        _setTokenURI(tokenId, newURI);
        usedURIs[newURI] = true;

        emit MetadataUpdated(tokenId, oldURI, newURI);
    }

    /// @notice Burn a token you own/ are approved to manage
    /// @dev Frees URI for reuse
    function burn(uint256 tokenId) external nonReentrant {
        address owner = ownerOf(tokenId);
        require(
            msg.sender == owner ||
                getApproved(tokenId) == msg.sender ||
                isApprovedForAll(owner, msg.sender),
            "Not owner or approved"
        );

        // Free old URI for reuse
        string memory uri = tokenURI(tokenId);
        usedURIs[uri] = false;

        _burn(tokenId);
        emit TokenBurned(tokenId);
    }

    // Emergency controls 

    /// @notice Pause minting and metadata changes
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
        emit ContractPaused(msg.sender);
    }

    /// @notice Unpause the contract
    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
        emit ContractUnpaused(msg.sender);
    }

    // Views 

    /// @notice How many tokens can still be minted
    function remainingSupply() external view returns (uint256) {
        return MAX_SUPPLY - tokenIdCounter;
    }

    // Internal helpers/ overrides 

    /// @dev Check if token has been minted (OZ V5 pattern)
    function _exists(uint256 tokenId) internal view returns (bool) {
        return _ownerOf(tokenId) != address(0);
    }

    /// @dev Block URI updates on frozen tokens
    function _setTokenURI(uint256 tokenId, string memory _tokenURI)
        internal
        override
    {
        require(!metadataFrozen[tokenId], "Metadata is frozen");
        super._setTokenURI(tokenId, _tokenURI);
    }

    /// @dev Handle interface detection for multiple inheritance
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(AccessControl, ERC721URIStorage)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }

    /// @dev Dont accept random ETH transfers
    receive() external payable {
        revert("ETH not accepted");
    }
}