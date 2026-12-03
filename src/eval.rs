use core::fmt;

use crate::ast::*;
use crate::store::*;
use crate::types::*;

#[derive(Debug, Clone)]
pub enum EvalError {
    AssertFail,
    NonZero,
    EmptyStack,
    SelfReference,
}

impl fmt::Display for EvalError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            EvalError::AssertFail => write!(f, "Assertion failure."),
            EvalError::NonZero => write!(f, "Pop destination non zero."),
            EvalError::EmptyStack => write!(f, "Tried to pop from an empty stack."),
            EvalError::SelfReference => write!(f, "Location assignment contains a self reference."),
        }
    }
}

pub fn eval_com(com: &Com, store: &mut Store) -> Result<(), EvalError> {
    match com {
        Com::Skip => {}
        Com::Seq(c0, c1) => {
            eval_com(c0, store)?;
            eval_com(c1, store)?;
        }
        Com::AddAss(l, r) => {
            if r.mentions(l) {
                return Err(EvalError::SelfReference);
            }
            let v = eval_rval(r, store)?;
            store.get_loc(l).0 += v;
        }
        Com::XorAss(l, r) => {
            if r.mentions(l) {
                return Err(EvalError::SelfReference);
            }
            let v = eval_rval(r, store)?;
            store.get_loc(l).0 ^= v;
        }
        Com::If(b0, c0, c1, b1) => {
            if eval_bexp(b0, store)? {
                eval_com(c0, store)?;
                if !eval_bexp(b1, store)? {
                    return Err(EvalError::AssertFail);
                }
            } else {
                eval_com(c1, store)?;
                if eval_bexp(b1, store)? {
                    return Err(EvalError::AssertFail);
                }
            }
        }
        Com::Loop(b0, c0, c1, b1) => {
            if !eval_bexp(b0, store)? {
                return Err(EvalError::AssertFail);
            }
            loop {
                eval_com(c0, store)?;
                if eval_bexp(b1, store)? {
                    break;
                }
                eval_com(c1, store)?;
                if eval_bexp(b0, store)? {
                    return Err(EvalError::AssertFail);
                }
            }
        }
        Com::Push(l, s) => {
            let v = store.get_loc(l).clone();
            store.push_stack_loc(s, v);
            *store.get_loc(l) = Num(0);
        }
        Com::Pop(l, s) => {
            if *store.get_loc(l) != Num(0) {
                return Err(EvalError::NonZero);
            }
            let v = store.pop_stack_loc(s).ok_or(EvalError::EmptyStack)?;
            *store.get_loc(l) = v;
        }
    }
    Ok(())
}

pub fn eval_rval(rval: &RVal, store: &mut Store) -> Result<i64, EvalError> {
    match rval {
        RVal::A(a) => eval_aexp(a, store),
        RVal::B(b) => match eval_bexp(b, store)? {
            true => Ok(1),
            false => Ok(0),
        },
    }
}

pub fn eval_bexp(bexp: &BExp, store: &mut Store) -> Result<bool, EvalError> {
    match bexp {
        BExp::True => Ok(true),
        BExp::False => Ok(false),
        BExp::Eq(a0, a1) => {
            let v0 = eval_aexp(a0, store)?;
            let v1 = eval_aexp(a1, store)?;
            Ok(v0 == v1)
        }
        BExp::Leq(a0, a1) => {
            let v0 = eval_aexp(a0, store)?;
            let v1 = eval_aexp(a1, store)?;
            Ok(v0 <= v1)
        }
        BExp::Not(b) => {
            let v = eval_bexp(b, store)?;
            Ok(!v)
        }
        BExp::And(b0, b1) => {
            let v0 = eval_bexp(b0, store)?;
            let v1 = eval_bexp(b1, store)?;
            Ok(v0 && v1)
        }
        BExp::Or(b0, b1) => {
            let v0 = eval_bexp(b0, store)?;
            let v1 = eval_bexp(b1, store)?;
            Ok(v0 || v1)
        }
    }
}

pub fn eval_aexp(aexp: &AExp, store: &mut Store) -> Result<i64, EvalError> {
    match aexp {
        AExp::Val(n) => Ok(n.0),
        AExp::Var(v) => Ok(store.get_loc(v).0),
        AExp::Exp(a0, o, a1) => {
            let v0 = eval_aexp(a0, store)?;
            let v1 = eval_aexp(a1, store)?;
            match o {
                AOp::Add => Ok(v0 + v1),
                AOp::Sub => Ok(v0 - v1),
                AOp::Mul => Ok(v0 * v1),
                AOp::Xor => Ok(v0 ^ v1),
            }
        }
    }
}
