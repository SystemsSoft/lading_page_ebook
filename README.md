# 450 Parcerias no Instagram — Landing page

Landing page do ebook de Rafael Melo, feita em **HTML + CSS + JavaScript puros** (sem build, sem framework).

## Estrutura

```
index.html              Página (landing + tela de pagamento confirmado)
css/style.css           Estilos e animações
js/main.js              Checkout Stripe, verificação do pagamento, animações
assets/images/          Capa do ebook
download/               Redireciona /download?session_id=... para a página
payment-success/        Redireciona /payment-success para a página
```

## Rodar localmente

```bash
python3 -m http.server 8080
```

Abra http://localhost:8080

## Fluxo de pagamento

1. O botão de compra leva ao link do Stripe.
2. O Stripe volta para a página com `session_id` (aceita `?session_id=...`, `#/download?session_id=...` ou `/download?session_id=...`).
3. A página consulta `ebook-status` no servidor e, se aprovado, mostra a tela de download.

## Publicar

Basta enviar os arquivos para qualquer hospedagem estática (Netlify, Vercel, GitHub Pages, S3, Hostinger etc.).
