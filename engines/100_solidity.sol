// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title 100Calc — Solidity fixed-point cell (library contract, no CLI).
/// @notice Solidity has no floats, so values are int256 fixed-point numbers scaled
///         by WAD = 1e18: the real number 12.5 is represented as 12500000000000000000.
///         `compute` implements + - * / on scaled operands; `parseNumber` converts a
///         decimal literal ("12", "-3.5", ".5", "5.") into the scaled representation.
///         Errors are reported by reverting (CalcError or Solidity's checked-arithmetic
///         panic on overflow), which is the on-chain equivalent of the cell's ERR.
contract Calc {
    int256 internal constant WAD = 1e18;
    error CalcError(string reason);

    /// @notice Parse a validated decimal literal into a 1e18-scaled int256.
    function parseNumber(string calldata s) external pure returns (int256) {
        bytes calldata b = bytes(s);
        uint256 i = 0; bool neg = false;
        if (b.length > 0 && (uint8(b[0]) == 43 || uint8(b[0]) == 45)) { neg = uint8(b[0]) == 45; i = 1; }
        int256 whole = 0; int256 frac = 0; uint256 decimals = 0; bool seenDigit = false; bool seenDot = false;
        for (; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c == 46) { if (seenDot) revert CalcError("bad number"); seenDot = true; }
            else if (c >= 48 && c <= 57) {
                seenDigit = true; uint256 d = uint256(c) - 48;
                if (seenDot) { if (decimals == 18) revert CalcError("too many decimals"); frac = frac * 10 + int256(d); decimals++; }
                else { whole = whole * 10 + int256(d); }
            } else revert CalcError("bad number");
        }
        if (!seenDigit) revert CalcError("bad number");
        int256 scaled = whole * WAD + frac * int256(uint256(10) ** (18 - decimals));
        return neg ? -scaled : scaled;
    }

    /// @notice Binary exponentiation on scaled values: result = (a/WAD)^n * WAD.
    function powScaled(int256 a, uint256 n) internal pure returns (int256 r) {
        r = WAD; int256 base = a;
        while (n > 0) { if ((n & 1) == 1) r = (r * base) / WAD; n >>= 1; if (n > 0) base = (base * base) / WAD; }
    }

    /// @notice On-chain `^` is integer exponentiation only: b must be an integral
    ///         number of WADs (b % WAD == 0); fractional exponents revert, since an
    ///         arbitrary real power has no exact fixed-point representation. Negative
    ///         integer exponents use the reciprocal (powScaled, then 1/result).
    function power(int256 a, int256 b) internal pure returns (int256) {
        if (b % WAD != 0) revert CalcError("non-integer exponent");
        int256 e = b / WAD; bool neg = e < 0; uint256 n = uint256(neg ? -e : e); int256 p = powScaled(a, n);
        if (!neg) return p; if (p == 0) revert CalcError("division by zero"); return (WAD * WAD) / p;
    }

    /// @notice Evaluate `a op b` on 1e18-scaled operands: + - * / ^.
    function compute(int256 a, string calldata op, int256 b) external pure returns (int256) {
        bytes32 h = keccak256(abi.encodePacked(op));
        if (h == keccak256(abi.encodePacked("+"))) return a + b; if (h == keccak256(abi.encodePacked("-"))) return a - b;
        if (h == keccak256(abi.encodePacked("*"))) return (a * b) / WAD;
        if (h == keccak256(abi.encodePacked("/"))) { if (b == 0) revert CalcError("division by zero"); return (a * WAD) / b; }
        if (h == keccak256(abi.encodePacked("^"))) return power(a, b);
        revert CalcError("unknown operator");
    }
}
