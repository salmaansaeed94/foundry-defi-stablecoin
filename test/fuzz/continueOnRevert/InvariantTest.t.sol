// SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;


import { Test} from "forge-std/Test.sol";
import { StdInvariant } from "forge-std/StdInvariant.sol";
import { DSCEngine } from "../../../src/DSCEngine.sol";
import { DecentralizedStableCoin } from "../../../src/DecentralizedStableCoin.sol";
import { HelperConfig } from "../../../script/HelperConfig.s.sol";
import { DeployDSC } from "../../../script/DeployDSC.s.sol";
import { ERC20Mock } from "@openzeppelin/contracts/mocks/ERC20Mock.sol";
import { ContinueOnRevertHandler } from "./ContinueOnRevertHandler.t.sol";
import { console } from "forge-std/console.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {Handler} from "../Handler.t.sol";
contract InvariantsTest is StdInvariant, Test{
    DeployDSC deployer;
    HelperConfig public config;
    DecentralizedStableCoin public dsc;
    DSCEngine public dsce;
    address public weth;
    address public wbtc;
Handler handler;


    function setUp() external {
        deployer = new DeployDSC();
        (dsc,dsce,config) = deployer.run();
        (, ,  weth, wbtc, ) = config.activeNetworkConfig();
        handler = new Handler(dsce,dsc);
        targetContract(address(handler));
    }

    function invariant_protocolMustHaveMoreValueThanTotalSupply() public view {
// get the value of all the collateral in protocol i.e contract address dsce
// compare it to all the DSC that is minted
// Collateral should always be more than or equal to the total minted DSC
    uint256 totalSupply = dsc.totalSupply();
    uint256 wethDeposited = IERC20(weth).balanceOf(address(dsce));
    uint256 wbtcDeposited = IERC20(wbtc).balanceOf(address(dsce));

    uint256 wethValue = dsce.getUsdValue(weth, wethDeposited);
    uint256 wbtcValue = dsce.getUsdValue(wbtc, wbtcDeposited);

    console.log("Times mint is called: ", handler.timesMintIsCalled());
    
    assert(wethValue + wbtcValue >= totalSupply);
    }
}