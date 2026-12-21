# Diária — gestão de equipe

Site responsivo para cadastrar funcionários e suas chaves Pix, lançar presenças e adiantamentos e calcular o fechamento semanal. O pagamento é feito pelo banco do responsável; o site permite copiar a chave Pix e registrar manualmente que a transferência foi concluída.

## Integração configurada

A aplicação já está conectada ao projeto Supabase. A Project URL e a chave **publishable** (pública) ficam no código de [index.html](./index.html), então não é necessário digitá-las no site. Essa chave foi feita para uso no navegador; o acesso aos dados é protegido por autenticação e políticas RLS. Nunca coloque uma chave `service_role` ou `sb_secret` no HTML.

O endereço publicado informado é `https://late-tree-14e2.trans-sua-log.workers.dev/`. No painel Supabase, em **Authentication > URL Configuration**, configure:

- **Site URL:** `https://late-tree-14e2.trans-sua-log.workers.dev`
- **Redirect URLs:** `https://late-tree-14e2.trans-sua-log.workers.dev/**`

O SQL inicial já foi executado no projeto. Para habilitar o histórico de alterações desta versão, execute novamente o arquivo `supabase.sql` atualizado no **SQL Editor** do Supabase. Ele cria a tabela privada de histórico, atualiza a função de gravação e solicita a atualização do cache da API; os registros existentes são mantidos. Se a tabela ainda não aparecer logo após a execução, aguarde alguns segundos e atualize o site.

Depois de publicar a versão atualizada no Cloudflare, abra o endereço acima e crie uma conta. Se a confirmação de e-mail estiver habilitada, confirme o endereço e retorne ao site para entrar.

## Uso

- Cadastre cada funcionário, a diária padrão e o tipo/chave Pix.
- Nos formulários de presença e adiantamento, digite o início do nome para filtrar e selecionar o funcionário. No adiantamento, só aparecem pessoas com presença na data selecionada.
- Lance uma presença individual ou use **Lançamento em lote** para marcar vários funcionários na mesma data; a diária pode ser ajustada por pessoa.
- Em **Pagamentos**, o calendário começa recolhido; use **Mostrar calendário** para abrir ou fechar. Ele destaca as datas com presença. Clique em duas datas para definir início e fim do período; use **Selecionar esta semana** para voltar à semana atual. O sistema calcula as diárias menos os adiantamentos, permite copiar a chave Pix, marcar os pagamentos realizados e exportar um PDF só com nomes e datas ou um fechamento completo com valores.
- O site bloqueia o registro de pagamentos para funcionários quando o período selecionado se sobrepõe a outro pagamento já registrado, para ajudar a evitar duplicidade.
- O cabeçalho mostra o estado da sincronização. Se houver falha, use **Tentar novamente**; se houver alterações locais pendentes após reabrir o site, a recuperação pede confirmação porque pode substituir dados alterados em outro dispositivo.
- Em **Pagamentos**, o histórico registra pagamentos marcados/desfeitos e alterações em presenças e adiantamentos. O sistema pede confirmação antes de alterar registros dentro de períodos pagos.

Marcar como pago é apenas um registro: não inicia nem confirma uma transferência bancária. Confira os dados do destinatário e faça o Pix no aplicativo do seu banco.

## Desenvolvimento local

Sirva a pasta por HTTP em vez de abrir o HTML como `file://`. Por exemplo, com Python instalado:

```powershell
python -m http.server 8000
```

Se testar localmente, adicione `http://localhost:8000/**` às **Redirect URLs** no Supabase.
