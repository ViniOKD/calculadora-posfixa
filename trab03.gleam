import gleam/result
import sgleam/check

// Representação dos tipos de Operador
pub type TipoOperador {
  Adicao
  Subtracao
  Multiplicacao
  Divisao
}

// Representação dos tipos de Simbolo
// Operando deve conter numeros maiores ou iguais a 0
// Operador deve conter um TipoOperador
pub type Simbolo {
  Operando(num: Int)
  Operador(op: TipoOperador)
}

// Representacao dos tipos de erros q podem ocorrer na aplicacao
// ExpressaoInvalida -> Expressao matematica no formato errado
// DivisaoPorZero -> Não existe divisao por zero na matematica
// ExpressaoVazia -> Expressao Vazia
// ParentesisErrado -> Parentesis no calculo infixo no lugar erradow
pub type Erros {
  ExpressaoInvalida
  DivisaoPorZero
  ExpressaoVazia
  ParentesisErrado
}

// Avalia uma expressao na notação pós-fixa
pub fn avalia_expressao(lst: List(Simbolo)) {
  avalia_expressao_aux(lst, [])
}

// Auxilixiar da funcao avalia_funcao, utiliza recursao em cauda 
pub fn avalia_expressao_aux(lst: List(Simbolo), pilha: List(Int)) {
  case lst {
    [] -> {
      // Quando a lst esta vazia, se a pilha tiver mais de um valor, a expressao é invalida

      case pilha {
        [result] -> Ok(result)
        _ -> Error(ExpressaoInvalida)
      }
    }
    [primeiro, ..resto] ->
      case primeiro {
        Operando(num) -> {
          avalia_expressao_aux(resto, [num, ..pilha])
        }
        Operador(op) -> {
          case pilha {
            [segundo, primeiro, ..resto_pilha] ->
              case aplica_operacao(op, segundo, primeiro) {
                Ok(result) ->
                  avalia_expressao_aux(resto, [result, ..resto_pilha])
                Error(e) -> Error(e)
              }
            _ -> Error(ExpressaoInvalida)
          }
        }
      }
  }
}

// Aplica operacao *op* a dois operandos inteiros   
pub fn aplica_operacao(
  op: TipoOperador,
  segundo: Int,
  primeiro: Int,
) -> Result(Int, Erros) {
  case op {
    Adicao -> Ok(primeiro + segundo)
    Subtracao -> Ok(primeiro - segundo)
    Multiplicacao -> Ok(primeiro * segundo)
    Divisao ->
      case segundo {
        0 -> Error(DivisaoPorZero)
        _ -> Ok(primeiro / segundo)
      }
  }
}

// Testes do avalia_expressao
// Cobrindo as 4 operacoes matematicas propostas e os casos de erro
pub fn avalia_expressao_examples() {
  let dez = Operando(10)
  let vinte = Operando(20)
  
  let l1 = [vinte, dez, Operador(Multiplicacao)]
  let l2 = [vinte, dez, Operador(Divisao)]
  let l3 = [vinte, dez, Operador(Adicao)]
  let l4 = [vinte, dez, Operador(Subtracao)]
  let e1 = [vinte, dez, Operando(30), Operador(Multiplicacao)]
  let e2 = [dez ,Operando(0), Operador(Divisao)]
  check.eq(avalia_expressao(l1), Ok(200))
  check.eq(avalia_expressao(l2), Ok(2))
  check.eq(avalia_expressao(l3), Ok(30))
  check.eq(avalia_expressao(l4), Ok(10))
  check.eq(avalia_expressao(e1), Error(ExpressaoInvalida))
  check.eq(avalia_expressao(e2), Error(DivisaoPorZero))
}
