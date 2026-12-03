#[derive(Clone, Debug, PartialEq, Eq, Hash)]
pub struct Loc(pub String);

#[derive(Clone, Debug, PartialEq, Eq, Hash)]
pub struct StackLoc(pub String);

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Num(pub i64);
