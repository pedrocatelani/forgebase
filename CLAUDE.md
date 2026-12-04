# Regras do repositório

- Sempre trabalhe em cima da `master` atualizada, ou da branch da feature atual.
- Minimize comentários no código, mantendo apenas o necessário.
- Trabalhe sempre com specs, que ficam na pasta `/specs` na raiz do repositório, numeradas em sequência (`NN-nome-em-kebab-case.md`; a `00` é o contexto do projeto).
- Antes de planejar ou implementar, consulte [specs/00-project-context.md](specs/00-project-context.md) (glossário, modelo de dados, convenções e guardrails) e mantenha-o atualizado.
- Sempre que possível, faça o planejamento com o Opus e a implementação com o Sonnet.
- Não faça commits, pushes ou PRs: o dev revisa o código após a implementação e ele mesmo commita, faz push e abre o PR.
- Sempre que pedido, complemente o README da feature conforme o modelo em `.github/pull_request_template.md` (se necessário, adicione informações objetivas).
