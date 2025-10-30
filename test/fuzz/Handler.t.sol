// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import { DSCEngine } from "../../../src/DSCEngine.sol";
import { DecentralizedStableCoin } from "../../../src/DecentralizedStableCoin.sol";
import { HelperConfig } from "../../../script/HelperConfig.s.sol";
import { DeployDSC } from "../../../script/DeployDSC.s.sol";
import { Test } from "forge-std/Test.sol";
import { ERC20Mock } from "../mocks/ERC20Mock.sol";
import { console } from "forge-std/console.sol";
import {MockV3Aggregator} from "../mocks/MockV3Aggregator.sol";
contract Handler is Test {

    DeployDSC deployer;
    HelperConfig public config;
    DecentralizedStableCoin public dsc;
    DSCEngine public dsce;
    uint256 MAX_DEPOSIT_AMOUNT = type(uint96).max;
    MockV3Aggregator public ethUsdPriceFeed;

    uint256 public timesMintIsCalled;
    address[] public usersWithCollateralDeposited;
    ERC20Mock weth;
    ERC20Mock wbtc;
    constructor(DSCEngine _dsce, DecentralizedStableCoin _dsc){
        dsce =_dsce;
        dsc = _dsc;

        address[] memory collateralTokens = dsce.getCollateralTokens();
        weth = ERC20Mock(collateralTokens[0]);
        wbtc = ERC20Mock(collateralTokens[1]);

        ethUsdPriceFeed = MockV3Aggregator(dsce.getCollateralTokenPriceFeed(address(weth)));

        console.log("WETH at: ", address(weth));
    console.log("WBTC at: ", address(wbtc));
    }
//  this breaks our invariant test sweep because it can reduce the collateral value drastically in our protocol
    // function updateCollateralPrice(uint96 newPrice) public {
    //     int256 newPriceInt = int256(uint256(newPrice));
    //     ethUsdPriceFeed.updateAnswer(newPriceInt);
    // }

/*
    function setUp() external {
        deployer = new DeployDSC();
        (dsc,dsce,config) = deployer.run();
        (, ,weth, wbtc,) = config.activeNetworkConfig();
        
        //targetContract(address(dsce));
    }
    */
// Redeem Collateral only if there are minted DSC

function redeemCollateral(uint256 collateralSeed, uint256 amountCollateral) public {
        ERC20Mock collateral = _getCollateralfromSeed(collateralSeed);
        uint256 maxCollateralToRedeem = dsce.getCollateralBalanceOfUser(address(collateral), msg.sender);

        amountCollateral = bound(amountCollateral, 0, maxCollateralToRedeem);
        if (amountCollateral == 0) {
            return;
            }
        dsce.redeemCollateral(address(collateral), amountCollateral);
}

function mintDsc(uint256 amount, uint256 addressSeed) public{
    //amount=bound (amount, 1, MAX_DEPOSIT_AMOUNT);
    if(usersWithCollateralDeposited.length == 0) {
        return;
    }
    address sender = usersWithCollateralDeposited[addressSeed % usersWithCollateralDeposited.length];
    (uint256 totalDscMinted, uint256 collateralValueInUsd) = dsce.getAccountInformation(sender);
    int256 maxDsctoMint = (int256(collateralValueInUsd)/2) - int256(totalDscMinted);
    
    if(maxDsctoMint < 0){
        return;
    }
    amount = bound(amount, 1,uint256(maxDsctoMint));
    if (amount == 0){
        return;
    }
    vm.startPrank(sender);
    dsce.mintDsc(amount);
    vm.stopPrank();
    timesMintIsCalled++;
}


function depositCollateral(uint256 collateralSeed, uint256 amountCollateral) public {
   ERC20Mock collateral = _getCollateralfromSeed(collateralSeed);
        amountCollateral = bound(amountCollateral, 1, MAX_DEPOSIT_AMOUNT);
    
     vm.startPrank(msg.sender);
        // 🧩 Mint fake collateral for the handler
    collateral.mint(msg.sender, amountCollateral);

    // 🧩 Approve DSCEngine to spend it
    collateral.approve(address(dsce), amountCollateral);

   // Now safely deposit
    dsce.depositCollateral(address(collateral), amountCollateral);


   vm.stopPrank();
   usersWithCollateralDeposited.push(msg.sender);
}
//Helper Function
function _getCollateralfromSeed(uint256 CollateralSeed) private view returns (ERC20Mock)
    {
    if (CollateralSeed % 2 == 0)
    {
        return ERC20Mock(weth);
    }
    return ERC20Mock(wbtc);
    }

}
