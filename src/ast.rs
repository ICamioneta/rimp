use crate::types::*;

#[derive(Debug, Clone)]
pub enum AExp {
    Val(Num),
    Var(Loc),
    Exp(Box<AExp>, AOp, Box<AExp>),
}

impl AExp {
    pub fn mentions(&self, l: &Loc) -> bool {
        match self {
            AExp::Val(_) => false,
            AExp::Var(v) => v == l,
            AExp::Exp(a0, _, a1) => a0.mentions(l) || a1.mentions(l),
        }
    }
}

#[derive(Debug, Clone, Copy)]
pub enum AOp {
    Add,
    Sub,
    Mul,
    Xor,
}

#[derive(Debug, Clone)]
pub enum BExp {
    True,
    False,
    Eq(AExp, AExp),
    Leq(AExp, AExp),
    Not(Box<BExp>),
    And(Box<BExp>, Box<BExp>),
    Or(Box<BExp>, Box<BExp>),
}

impl BExp {
    pub fn mentions(&self, l: &Loc) -> bool {
        match self {
            BExp::True => false,
            BExp::False => false,
            BExp::Eq(a0, a1) => a0.mentions(l) || a1.mentions(l),
            BExp::Leq(a0, a1) => a0.mentions(l) || a1.mentions(l),
            BExp::Not(b) => b.mentions(l),
            BExp::And(b0, b1) => b0.mentions(l) || b1.mentions(l),
            BExp::Or(b0, b1) => b0.mentions(l) || b1.mentions(l),
        }
    }
}

#[derive(Debug, Clone)]
pub enum RVal {
    A(AExp),
    B(BExp),
}

impl RVal {
    pub fn mentions(&self, l: &Loc) -> bool {
        match self {
            RVal::A(a) => a.mentions(l),
            RVal::B(b) => b.mentions(l),
        }
    }
}

#[derive(Debug, Clone)]
pub enum Com {
    Skip,
    Seq(Box<Com>, Box<Com>),
    AddAss(Loc, RVal),
    XorAss(Loc, RVal),
    If(BExp, Box<Com>, Box<Com>, BExp),
    Loop(BExp, Box<Com>, Box<Com>, BExp),
    Push(Loc, StackLoc),
    Pop(Loc, StackLoc),
}
