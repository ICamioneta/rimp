//! RIMP parser.
//!
//! The grammar is in `grammar.lalrpop`, build.rs turns it into an LR(1)
//! parser at compile time. This module wires the logos lexer into it and
//! holds the helpers the grammar's actions use to build the AST and desugar
//! the shorthands from readme.md.

use lalrpop_util::lalrpop_mod;

use crate::ast::*;
use crate::tokens::{LexError, Token, lex};
use crate::types::*;

lalrpop_mod!(#[allow(clippy::all, unused)] grammar);

pub type ParseError = lalrpop_util::ParseError<usize, Token, (usize, LexError)>;

/// Parses a whole RIMP program into a command.
pub fn parse(src: &str) -> Result<Com, ParseError> {
    grammar::ProgramParser::new().parse(lex(src))
}

// ---------------------------------------------------------------------------
// Builders
// ---------------------------------------------------------------------------

pub fn seq(c0: Com, c1: Com) -> Com {
    Com::Seq(Box::new(c0), Box::new(c1))
}

pub fn bin(a0: AExp, op: AOp, a1: AExp) -> AExp {
    AExp::Exp(Box::new(a0), op, Box::new(a1))
}

pub fn not(b: BExp) -> BExp {
    BExp::Not(Box::new(b))
}

pub fn and(b0: BExp, b1: BExp) -> BExp {
    BExp::And(Box::new(b0), Box::new(b1))
}

pub fn or(b0: BExp, b1: BExp) -> BExp {
    BExp::Or(Box::new(b0), Box::new(b1))
}

// ---------------------------------------------------------------------------
// Shorthands (readme.md, "Shorthand")
// ---------------------------------------------------------------------------

/// `X <=> Y := X ^= Y; Y ^= X; X ^= Y`
pub fn swap(x: Loc, y: Loc) -> Com {
    let x_ass_y = || Com::XorAss(x.clone(), RVal::A(AExp::Var(y.clone())));
    let y_ass_x = Com::XorAss(y.clone(), RVal::A(AExp::Var(x.clone())));
    seq(seq(x_ass_y(), y_ass_x), x_ass_y())
}

/// `X -= b := if b then X += -1 else skip fi b`
/// `X -= a := X += 0 - a` (also covers `X -= n` and `X -= Y`)
pub fn sub_ass(x: Loc, r: RVal) -> Com {
    match r {
        RVal::B(b) => Com::If(
            b.clone(),
            Box::new(Com::AddAss(x, RVal::A(AExp::Val(Num(-1))))),
            Box::new(Com::Skip),
            b,
        ),
        RVal::A(a) => Com::AddAss(x, RVal::A(neg(a))),
    }
}

/// `X where b is expected := X = 1`
pub fn bare_name(x: Loc) -> BExp {
    BExp::Eq(AExp::Var(x), AExp::Val(Num(1)))
}

/// `-a := 0 - a`
pub fn neg(a: AExp) -> AExp {
    bin(AExp::Val(Num(0)), AOp::Sub, a)
}

/// `a != a' := not (a = a')`
pub fn not_eq(a0: AExp, a1: AExp) -> BExp {
    not(BExp::Eq(a0, a1))
}

/// `a < a' := a + 1 <= a'`
pub fn less(a0: AExp, a1: AExp) -> BExp {
    BExp::Leq(bin(a0, AOp::Add, AExp::Val(Num(1))), a1)
}

/// `a >= a' := a' <= a`
pub fn more_eq(a0: AExp, a1: AExp) -> BExp {
    BExp::Leq(a1, a0)
}

/// `a > a' := a' < a`
pub fn more(a0: AExp, a1: AExp) -> BExp {
    less(a1, a0)
}

/// `b xor b' := (b or b') and not (b and b')`
pub fn xor(b0: BExp, b1: BExp) -> BExp {
    and(or(b0.clone(), b1.clone()), not(and(b0, b1)))
}
