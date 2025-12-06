import gleam/list
import gleam/result
import sgleam/check

// Representação dos tipos de Operador
pub type Operador {
  Adicao
  Subtracao
  Multiplicacao
  Divisao
}

// Representação dos tipos de Simbolo na notacao posfixa
// POperando deve conter numeros maiores ou iguais a 0
// POperador deve conter um Operador
pub type PSimbolo {
  POperando(num: Int)
  POperador(op: Operador)
}

// Representacao dos tipos de simbolo na notacao infixa
// IOperando deve conter numeros maiores ou iguais a 0
// IOperador deve conter um Operador
// IPEsquerdo e IPDireito representam Parentesis Esquerdo '(' e Parentesis Direito ')', respectivamente
pub type ISimbolo {
  IOperando(num: Int)
  IOperador(op: Operador)
  IPEsquerdo
  IPDireito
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

// Funcao principal 
// Calcula uma expressao Infixa 
pub fn calcula_infixa(lst: List(ISimbolo)) {
  let expressao_convertida = converte_infixa_posfixa(lst)
  calcula_posfixa(expressao_convertida)
}

// Avalia uma expressao na notação pós-fixa
pub fn calcula_posfixa(lst: List(PSimbolo)) {
  calcula_posfixa_aux(lst, [])
}

// Auxilixiar da funcao avalia_funcao, utiliza recursao em cauda 
pub fn calcula_posfixa_aux(lst: List(PSimbolo), pilha: List(Int)) -> Result(Int, Erros) {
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
        POperando(num) -> {
          calcula_posfixa_aux(resto, [num, ..pilha])
        }
        POperador(op) -> {
          case pilha {
            [segundo, primeiro, ..resto_pilha] ->
              case aplica_operacao(op, primeiro, segundo) {
                Ok(result) ->
                  calcula_posfixa_aux(resto, [result, ..resto_pilha])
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
  op: Operador,
  primeiro: Int,
  segundo: Int,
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

// Verifica a precedencia de um operador 
fn precedencia(op: Operador) -> Int {
  case op {
    Multiplicacao | Divisao -> 2
    Adicao | Subtracao -> 1
  }
}

// Converte uma expressao Infixa para Posfixa
pub fn converte_infixa_posfixa(lst: List(ISimbolo)) -> List(PSimbolo) {
  let lst_convertida = converte_infixa_posfixa_aux(lst, [], [])
  case lst_convertida {
    Ok(result) -> result
    Error(_e) -> []
  }
}

// Auxiliar da converte_infixa_posfixa, utiliza recursao em cauda
pub fn converte_infixa_posfixa_aux(
  entrada: List(ISimbolo),
  pilha_operadores: List(ISimbolo),
  saida: List(PSimbolo),
) -> Result(List(PSimbolo), Erros) {
  case entrada {
    [] ->
    // Desempilha todos os operadores
      case verifica_parentesis(pilha_operadores) {
        True -> Error(ParentesisErrado)
        False -> {
          let resultado = desempilha_operadores(pilha_operadores, saida)
          let invertida = list.fold(resultado, [], fn (acumulador, simbolo) {[simbolo, ..acumulador]})
          Ok(invertida)
        }
      }
    [primeiro, ..resto] ->
      case primeiro {
        IOperando(num) ->
          converte_infixa_posfixa_aux(resto, pilha_operadores, [
            POperando(num),
            ..saida
          ])
        IOperador(op) -> {
          let #(nova_pilha, nova_saida) =
            desempilhar_por_precedencia(op, pilha_operadores, saida)
          converte_infixa_posfixa_aux(
            resto,
            [IOperador(op), ..nova_pilha],
            nova_saida,
          )
        }
        IPDireito ->
          case desempilha_ate_parenteresis_esquerdo(pilha_operadores, saida) {
            Ok(#(nova_pilha, nova_saida)) ->
              converte_infixa_posfixa_aux(resto, nova_pilha, nova_saida)
            Error(e) -> Error(e)
          }
        IPEsquerdo ->
          converte_infixa_posfixa_aux(
            resto,
            [IPEsquerdo, ..pilha_operadores],
            saida,
          )
      }
  }
}

// Verifica se há operadores na pilha com precendencia maior ou igual
// Se houver -> 1. desempilha-los e adiciona-los a saida
//              2. empilhar o novo operador
// Caso nao tenha -> Empilha o operador_atual depois da funcao
pub fn desempilhar_por_precedencia(
  operador_atual: Operador,
  pilha: List(ISimbolo),
  saida: List(PSimbolo),
) -> #(List(ISimbolo), List(PSimbolo)) {
  case pilha {
    [IOperador(op), ..resto] ->
      case precedencia(op) >= precedencia(operador_atual) {
        True ->
          desempilhar_por_precedencia(operador_atual, resto, [
            POperador(op),
            ..saida
          ])
        False -> #(pilha, saida)
      }
    _ -> #(pilha, saida)
  }
}

// Desempilha uma pilha com ISimbolo até encontrar um IPEsquerdo
pub fn desempilha_ate_parenteresis_esquerdo(
  pilha: List(ISimbolo),
  saida: List(PSimbolo),
) -> Result(#(List(ISimbolo), List(PSimbolo)), Erros){
  case pilha {
    [] -> Error(ParentesisErrado)
    [IPEsquerdo, ..resto] -> Ok(#(resto, saida))
    [IOperador(op), ..resto] ->
      desempilha_ate_parenteresis_esquerdo(resto, [POperador(op), ..saida])
    _ -> Error(ParentesisErrado)
  }
}

// Desempilha os operadores restantes
pub fn desempilha_operadores(
  pilha: List(ISimbolo),
  saida: List(PSimbolo),
) -> List(PSimbolo) {
  case pilha {
    [] -> saida
    [IOperador(op), ..resto] ->
      desempilha_operadores(resto, [POperador(op), ..saida])
    [_, ..resto] -> desempilha_operadores(resto, saida)
  }
}

// Verifica se há algum parentesis restante na pilha de operadores,
// Se há -> Retorna True
// Caso contrario -> Retorna False
pub fn verifica_parentesis(pilha: List(ISimbolo)) -> Bool {
  list.fold(pilha, False, fn(acumulador, simbolo) {
    case simbolo {
      IPEsquerdo | IPDireito -> True
      _ -> acumulador
    }
  })
}

// Testes da verifica_parentesis
pub fn verifica_parentesis_examples() {
  let l1 = [IOperador(Multiplicacao), IOperador(Adicao)]
  let l2 = [IPDireito, ..l1]
  let l3 = [IPEsquerdo, ..l1]
  check.eq(verifica_parentesis(l1), False)
  check.eq(verifica_parentesis(l2), True)
  check.eq(verifica_parentesis(l3), True)
}

// Testes da desempilha_operadores
pub fn desempilha_operadores_examples() {
  check.eq(
    desempilha_operadores(
      [IOperador(Multiplicacao), IOperador(Adicao), IOperador(Divisao)],
      [],
    ),
    [POperador(Divisao), POperador(Adicao), POperador(Multiplicacao)],
  )
}

// Testes da desempilha_ate_parentesis_esquerdo
pub fn desempilha_ate_parenteresis_esquerdo_examples() {
  check.eq(
    desempilha_ate_parenteresis_esquerdo(
      [IOperador(Multiplicacao), IOperador(Adicao), IPEsquerdo],
      [],
    ),
    Ok(#([], [POperador(Adicao), POperador(Multiplicacao)])),
  )
  check.eq(
    desempilha_ate_parenteresis_esquerdo(
      [IPEsquerdo, IOperador(Multiplicacao)],
      [],
    ),
    Ok(#([IOperador(Multiplicacao)], [])),
  )
}

// Testes do calcula_posfixa
// Cobrindo as 4 operacoes matematicas propostas e os casos de erro
pub fn calcula_posfixa_examples() {
  let dez = POperando(10)
  let vinte = POperando(20)
  let trinta = POperando(30)
  let t1 = [vinte, dez, POperador(Multiplicacao)]
  let t2 = [vinte, dez, POperador(Divisao)]
  let t3 = [vinte, dez, POperador(Adicao)]
  let t4 = [vinte, dez, POperador(Subtracao)]
  let t5 = [dez, vinte, POperador(Adicao), trinta, POperador(Adicao)]
  let t6 = [vinte, dez, POperador(Subtracao), trinta, POperador(Multiplicacao)]
  let e1 = [vinte, dez, trinta, POperador(Multiplicacao)]
  let e2 = [dez, POperando(0), POperador(Divisao)]
  check.eq(calcula_posfixa(t1), Ok(200))
  check.eq(calcula_posfixa(t2), Ok(2))
  check.eq(calcula_posfixa(t3), Ok(30))
  check.eq(calcula_posfixa(t4), Ok(10))
  check.eq(calcula_posfixa(t5), Ok(60))
  check.eq(calcula_posfixa(t6), Ok(300))
  check.eq(calcula_posfixa(e1), Error(ExpressaoInvalida))
  check.eq(calcula_posfixa(e2), Error(DivisaoPorZero))
}

// Testes do aplica_operacao, cobrindo as 4 operacoes e o caso de erro DivisaoPorZero
pub fn aplica_operacao_examples() {
  let dez = 10
  let vinte = 20
  let trinta = 30
  check.eq(aplica_operacao(Subtracao, dez, vinte), Ok(-10))
  check.eq(aplica_operacao(Multiplicacao, dez, vinte), Ok(200))
  check.eq(aplica_operacao(Divisao, trinta, dez), Ok(3))
  check.eq(aplica_operacao(Adicao, trinta, dez), Ok(40))
  check.eq(aplica_operacao(Divisao, dez, 0), Error(DivisaoPorZero))
}

// Testes de precedencia
pub fn precedencia_examples() {
  check.eq(precedencia(Multiplicacao), 2)
  check.eq(precedencia(Divisao), 2)
  check.eq(precedencia(Adicao), 1)
  check.eq(precedencia(Subtracao), 1)
}

// Testes de desempilhar_por_precedencia
pub fn desempilhar_por_precedencia_examples() {
  check.eq(
    desempilhar_por_precedencia(Multiplicacao, [IOperador(Adicao)], [
      POperando(5),
      POperando(3),
    ]),
    #([IOperador(Adicao)], [POperando(5), POperando(3)]),
  )
  check.eq(
    desempilhar_por_precedencia(Adicao, [IOperador(Multiplicacao)], [
      POperando(5),
      POperando(3),
    ]),
    #([], [POperador(Multiplicacao), POperando(5), POperando(3)]),
  )
}

// Testes de calcula_infixa
pub fn calcula_infixa_examples(){
  let l1 = [IOperando(3), IOperador(Adicao), IOperando(5)]
  let l2 = [IOperando(5), IOperador(Multiplicacao), IOperando(3), IOperador(Adicao), IOperando(10)]
  let l3 = [IPEsquerdo, IOperando(10), IOperador(Adicao), IOperando(5), IPDireito, IOperador(Multiplicacao), IOperando(10)]
  let l4 = [IOperando(20), IOperador(Multiplicacao), IPEsquerdo, IOperando(10),IOperador(Adicao), IOperando(20), IPDireito, IOperador(Subtracao), IOperando(10)]
  check.eq(calcula_infixa(l1), Ok(8))
  check.eq(calcula_infixa(l2), Ok(25))
  check.eq(calcula_infixa(l3), Ok(150))
  check.eq(calcula_infixa(l4), Ok(590))
}