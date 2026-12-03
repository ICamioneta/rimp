use logos::Logos;
use std::num::ParseIntError;

#[derive(Default, Debug, Clone, PartialEq)]
pub enum LexError {
    InvalidInteger(String),
    #[default]
    Other,
}

impl From<ParseIntError> for LexError {
    fn from(err: ParseIntError) -> Self {
        LexError::InvalidInteger(err.to_string())
    }
}

#[derive(Logos, Debug, PartialEq, Clone)]
#[logos(error = LexError)]
#[logos(skip r"[ \t\r\n]+")]
#[logos(skip(r"//[^\n]*", allow_greedy = true))]
pub enum Token {
    // base
    #[token("+=")]
    AddAss,
    #[token("^=")]
    XorAss,
    #[token("-=")]
    MinAss, // here for lexing reasons.

    #[token("+")]
    Plus,
    #[token("-")]
    Minus,
    #[token("*")]
    Mult,
    #[token("^")]
    Xor,

    #[token("true")]
    True,
    #[token("false")]
    False,

    #[token("=")]
    Equals,
    #[token("<=")]
    LessEq,

    #[token("not")]
    Not,
    #[token("and")]
    And,
    #[token("or")]
    Or,

    #[token("skip")]
    Skip,
    #[token(";")]
    Seq,

    #[token("if")]
    If,
    #[token("then")]
    Then,
    #[token("else")]
    Else,
    #[token("fi")]
    Fi,

    #[token("from")]
    From,
    #[token("do")]
    Do,
    #[token("loop")]
    Loop,
    #[token("until")]
    Until,

    #[token("push")]
    Push,
    #[token("pop")]
    Pop,

    // extended
    #[token("<=>")]
    Swap,

    // Negation picks up the Minus token
    #[token("!=")]
    NotEq,
    #[token("<")]
    Less,
    #[token(">=")]
    MoreEq,
    #[token(">")]
    More,
    #[token("xor")]
    BoolXor,

    // grouping (not in the spec; lets the programmer force evaluation order)
    #[token("(")]
    LParen,
    #[token(")")]
    RParen,

    // names
    #[regex("[0-9]+", |lex| lex.slice().parse::<i64>())]
    Num(i64),
    #[regex("[A-Za-z_][A-Za-z0-9_]*", |lex| lex.slice().to_string())]
    Name(String),
}

/// Adapts the logos lexer to the stream LALRPOP expects from an external
/// lexer: `(start, token, end)` triples, or the lex error with its position.
pub fn lex(src: &str) -> impl Iterator<Item = Result<(usize, Token, usize), (usize, LexError)>> + '_ {
    Token::lexer(src)
        .spanned()
        .map(|(tok, span)| match tok {
            Ok(tok) => Ok((span.start, tok, span.end)),
            Err(err) => Err((span.start, err)),
        })
}
