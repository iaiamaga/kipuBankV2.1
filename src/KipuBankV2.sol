// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";
import "@chainlink/contracts/src/v0.8/interfaces/AggregatorV3Interface.sol";

/**
 * @title KipuBankV2
 * @author Magaiaia
 * @notice Upgraded bank contract with multi-token support, access control, and Chainlink integration
 * @dev Production-ready banking contract supporting native ETH and ERC20 tokens
 */
contract KipuBankV2 is Ownable {
    using SafeERC20 for IERC20;

    /*///////////////////////
           CONSTANTS
    ///////////////////////*/
    uint256 public constant USDC_DECIMALS = 6;
    uint256 public constant ETH_DECIMALS = 18;
    uint256 public constant AMOUNT_PER_WITHDRAW = 1 * 10 ** 16; // 0.01 ETH equivalent limit
    
    /*///////////////////////
           IMMUTABLES
    ///////////////////////*/
    uint256 public immutable i_usdBankCap;
    AggregatorV3Interface public immutable i_ethUsdPriceFeed;
    IERC20 public immutable i_usdcToken;

    /*///////////////////////
           STORAGE
    ///////////////////////*/
    // Original variables
    uint256 public s_depositsCounter;
    uint256 public s_withdrawsCounter;
    
    // Enhanced vault for multi-token support
    mapping(address => mapping(address => uint256)) public s_vault; // user => token => balance
    mapping(address => bool) public s_supportedTokens;
    mapping(address => uint8) public s_tokenDecimals; // Store decimals for each token
    address[] public s_supportedTokensList; // Array for easy iteration
    uint256 public s_totalValueInUSD;

    /*///////////////////////
           EVENTS
    ///////////////////////*/
    event KipuBankV2_Deposited(
        address indexed user,
        address indexed token,
        uint256 amount,
        uint256 usdValue
    );
    event KipuBankV2_Withdrawn(
        address indexed user,
        address indexed token,
        uint256 amount,
        uint256 usdValue
    );
    event KipuBankV2_TokenAdded(address indexed token, uint8 decimals);
    event KipuBankV2_TokenRemoved(address indexed token);

    /*///////////////////////
           ERRORS
    ///////////////////////*/
    error KipuBankV2_BankCapReached(uint256 usdCap, uint256 currentUsdValue);
    error KipuBankV2_AmountExceedBalance(address token, uint256 amount, uint256 balance);
    error KipuBankV2_TransferFailed(bytes reason);
    error KipuBankV2_InvalidToken(address token);
    error KipuBankV2_InvalidAmount();
    error KipuBankV2_PriceFeedError();
    error KipuBankV2_WithdrawalLimitExceeded(uint256 amount, uint256 limit);
    error KipuBankV2_TokenAlreadySupported(address token);
    error KipuBankV2_CannotRemoveNativeToken();

    /*///////////////////////
          MODIFIERS
    ///////////////////////*/
    modifier validToken(address token) {
        if (!s_supportedTokens[token] && token != address(0)) {
            revert KipuBankV2_InvalidToken(token);
        }
        _;
    }

    modifier validAmount(uint256 amount) {
        if (amount == 0) revert KipuBankV2_InvalidAmount();
        _;
    }

    modifier withdrawalLimitCheck(address token, uint256 amount) {
        if (token == address(0) && amount > AMOUNT_PER_WITHDRAW) {
            revert KipuBankV2_WithdrawalLimitExceeded(amount, AMOUNT_PER_WITHDRAW);
        }
        _;
    }

    /**
     * @notice modifier to check if the amount follows some conditions (DEPRECATED - for backward compatibility only)
     * @param _amount eth amount to withdraw
     * @dev must revert if the amount is bigger than the user balance or is bigger than the AMOUNT_PER_WITHDRAW threshold.
     */
    modifier amountCheck(uint256 _amount) {
        uint256 userBalance = s_vault[msg.sender][address(0)];
        if (_amount > userBalance || _amount > AMOUNT_PER_WITHDRAW) {
            revert KipuBankV2_AmountExceedBalance(address(0), _amount, userBalance);
        }
        _;
    }

    /*///////////////////////
         CONSTRUCTOR
    ///////////////////////*/
    constructor(
        uint256 _usdBankCap,
        address _ethUsdPriceFeed,
        address _usdcToken
    ) Ownable(msg.sender) {
        i_usdBankCap = _usdBankCap;
        i_ethUsdPriceFeed = AggregatorV3Interface(_ethUsdPriceFeed);
        i_usdcToken = IERC20(_usdcToken);
        
        // Initialize supported tokens
        s_supportedTokens[address(0)] = true; // Native ETH
        s_supportedTokensList.push(address(0));
        s_tokenDecimals[address(0)] = 18;

        s_supportedTokens[_usdcToken] = true;
        s_supportedTokensList.push(_usdcToken);
        s_tokenDecimals[_usdcToken] = 6;
    }

    /*///////////////////////
         ADMIN FUNCTIONS
    ///////////////////////*/
    /**
     * @notice Add a new supported ERC20 token
     * @param token Address of the ERC20 token to support
     */
    function addSupportedToken(address token) external onlyOwner {
        if (s_supportedTokens[token]) {
            revert KipuBankV2_TokenAlreadySupported(token);
        }

        // Get token decimals
        uint8 decimals = IERC20Metadata(token).decimals();
        
        s_supportedTokens[token] = true;
        s_supportedTokensList.push(token);
        s_tokenDecimals[token] = decimals;

        emit KipuBankV2_TokenAdded(token, decimals);
    }

    /**
     * @notice Remove a supported ERC20 token (cannot remove native ETH)
     * @param token Address of the ERC20 token to remove
     */
    function removeSupportedToken(address token) external onlyOwner {
        if (token == address(0)) {
            revert KipuBankV2_CannotRemoveNativeToken();
        }
        if (!s_supportedTokens[token]) {
            revert KipuBankV2_InvalidToken(token);
        }

        s_supportedTokens[token] = false;
        
        // Remove from array
        for (uint256 i = 0; i < s_supportedTokensList.length; i++) {
            if (s_supportedTokensList[i] == token) {
                s_supportedTokensList[i] = s_supportedTokensList[s_supportedTokensList.length - 1];
                s_supportedTokensList.pop();
                break;
            }
        }

        emit KipuBankV2_TokenRemoved(token);
    }

    /*///////////////////////
         USER FUNCTIONS
    ///////////////////////*/
    /**
     * @notice Deposit native ETH (DEPRECATED - use depositETH instead)
     * @dev This function is kept for backward compatibility but should not be used in new integrations
     */
    function deposit() external payable {
        if (address(this).balance > _getETHBankCap()) {
            revert KipuBankV2_BankCapReached(i_usdBankCap, s_totalValueInUSD);
        }

        s_depositsCounter++;
        s_vault[msg.sender][address(0)] += msg.value;

        uint256 usdValue = _convertToUSD(address(0), msg.value);
        s_totalValueInUSD += usdValue;

        emit KipuBankV2_Deposited(msg.sender, address(0), msg.value, usdValue);
    }

    /**
     * @notice Deposit native ETH
     */
    function depositETH() external payable validAmount(msg.value) {
        _deposit(address(0), msg.value);
    }

    /**
     * @notice Deposit ERC20 tokens
     * @param token Token address to deposit
     * @param amount Amount to deposit
     */
    function depositToken(address token, uint256 amount) 
        external 
        validToken(token) 
        validAmount(amount) 
    {
        IERC20(token).safeTransferFrom(msg.sender, address(this), amount);
        _deposit(token, amount);
    }

    /**
     * @notice Withdraw ETH (DEPRECATED - use withdrawToken instead)
     * @param _amount Amount to withdraw
     * @dev This function is kept for backward compatibility but should not be used in new integrations
     */
    function withdraw(uint256 _amount) external amountCheck(_amount) {
        s_withdrawsCounter++;
        s_vault[msg.sender][address(0)] -= _amount;

        uint256 usdValue = _convertToUSD(address(0), _amount);
        s_totalValueInUSD -= usdValue;

        emit KipuBankV2_Withdrawn(msg.sender, address(0), _amount, usdValue);

        _processTransfer(address(0), _amount);
    }

    /**
     * @notice Withdraw tokens
     * @param token Token address to withdraw
     * @param amount Amount to withdraw
     */
    function withdrawToken(address token, uint256 amount) 
        external 
        validToken(token) 
        validAmount(amount) 
        withdrawalLimitCheck(token, amount)
    {
        uint256 userBalance = s_vault[msg.sender][token];
        if (amount > userBalance) {
            revert KipuBankV2_AmountExceedBalance(token, amount, userBalance);
        }

        // Checks-Effects-Interactions pattern
        s_vault[msg.sender][token] -= amount;
        s_withdrawsCounter++;
        
        uint256 usdValue = _convertToUSD(token, amount);
        s_totalValueInUSD -= usdValue;

        emit KipuBankV2_Withdrawn(msg.sender, token, amount, usdValue);

        _processTransfer(token, amount);
    }

    /*///////////////////////
         VIEW FUNCTIONS
    ///////////////////////*/
    function getUserBalance(address user, address token) 
        external 
        view 
        returns (uint256) 
    {
        return s_vault[user][token];
    }

    function getUserTotalBalanceInUSD(address user) 
        external 
        view 
        returns (uint256 totalBalance) 
    {
        for (uint256 i = 0; i < s_supportedTokensList.length; i++) {
            address token = s_supportedTokensList[i];
            uint256 balance = s_vault[user][token];
            totalBalance += _convertToUSD(token, balance);
        }
    }

    function getTotalValueInUSD() external view returns (uint256) {
        return s_totalValueInUSD;
    }

    function getETHPrice() public view returns (uint256) {
        (, int256 price,,,) = i_ethUsdPriceFeed.latestRoundData();
        if (price <= 0) revert KipuBankV2_PriceFeedError();
        return uint256(price);
    }

    function getSupportedTokens() external view returns (address[] memory) {
        return s_supportedTokensList;
    }

    function getTokenDecimals(address token) external view returns (uint8) {
        return s_tokenDecimals[token];
    }

    function isTokenSupported(address token) external view returns (bool) {
        return s_supportedTokens[token];
    }

    /**
     * @notice Backward compatible contract balance function
     */
    function contractBalance() external view returns (uint256 _balance) {
        _balance = address(this).balance;
    }

    /*///////////////////////
        INTERNAL FUNCTIONS
    ///////////////////////*/
    function _deposit(address token, uint256 amount) internal {
        uint256 usdValue = _convertToUSD(token, amount);
        uint256 newTotalValue = s_totalValueInUSD + usdValue;

        if (newTotalValue > i_usdBankCap) {
            revert KipuBankV2_BankCapReached(i_usdBankCap, newTotalValue);
        }

        // Checks-Effects-Interactions pattern
        s_vault[msg.sender][token] += amount;
        s_depositsCounter++;
        s_totalValueInUSD = newTotalValue;

        emit KipuBankV2_Deposited(msg.sender, token, amount, usdValue);
    }

    function _convertToUSD(address token, uint256 amount) internal view returns (uint256) {
        if (token == address(0)) {
            // ETH to USD conversion
            uint256 ethPrice = getETHPrice();
            uint256 tokenDecimals = s_tokenDecimals[token];
            return (amount * ethPrice) / (10 ** (tokenDecimals + 8 - USDC_DECIMALS));
        } else {
            // ERC20 token conversion
            // For now, we assume 1:1 conversion for non-ETH tokens
            // In production, you would add price feeds for each token
            uint256 tokenDecimals = s_tokenDecimals[token];
            
            // Convert to USDC decimals (6)
            if (tokenDecimals > USDC_DECIMALS) {
                return amount / (10 ** (tokenDecimals - USDC_DECIMALS));
            } else if (tokenDecimals < USDC_DECIMALS) {
                return amount * (10 ** (USDC_DECIMALS - tokenDecimals));
            } else {
                return amount;
            }
        }
    }

    function _processTransfer(address token, uint256 amount) internal {
        if (token == address(0)) {
            // Native ETH transfer
            (bool success, bytes memory data) = msg.sender.call{value: amount}("");
            if (!success) revert KipuBankV2_TransferFailed(data);
        } else {
            // ERC20 transfer
            IERC20(token).safeTransfer(msg.sender, amount);
        }
    }

    function _getETHBankCap() internal view returns (uint256) {
        // Convert USD cap to ETH equivalent for backward compatibility
        uint256 ethPrice = getETHPrice();
        return (i_usdBankCap * (10 ** (ETH_DECIMALS + 8 - USDC_DECIMALS))) / ethPrice;
    }

    /*///////////////////////
         RECEIVE FUNCTION
    ///////////////////////*/
    receive() external payable {
        // Allow contract to receive ETH
    }
}