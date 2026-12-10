// Escala Ótica Taq — Worker entrypoint (Cloudflare Workers com Static Assets)
// A Cloudflare hoje cria projetos novos como Worker com apenas arquivos
// estáticos, e nesse modo não deixa adicionar bindings. Este arquivo
// é o script do Worker: sem ele, não há nada para ligar o D1.
// Com ele, Settings > Bindings desbloqueia e o DB pode ser ligado.
// Rotas:
//   /api/funcionarios /api/escalas /api/marcacoes /api/ocorrencias /api/anotacoes
//   qualquer outro caminho -> arquivo estático (admin/, funcionario/)
// Binding D1: DB (ligar no painel, depois do deploy deste arquivo)

const TABLES = {
  funcionarios: {
    cols: ["nome", "cpf", "rg", "cargo", "setor", "telefone", "email", "admissao", "situacao", "observacao", "escala_id"],
    filters: ["escala_id", "situacao"],
  },
  escalas: {
    cols: ["nome", "tipo", "modo", "entrada", "saida", "intervalo_min", "dias_trabalho", "dias_folga", "ciclo_inicio", "folgas_extras_mes", "observacao"],
    filters: ["tipo", "modo"],
  },
  marcacoes: {
    cols: ["funcionario_id", "data", "tipo", "motivo", "observacao"],
    filters: ["funcionario_id", "data", "tipo"],
  },
  ocorrencias: {
    cols: ["funcionario_id", "tipo", "data", "hora", "motivo", "observacao"],
    filters: ["funcionario_id", "data", "tipo"],
  },
  anotacoes: {
    cols: ["funcionario_id", "categoria", "texto", "data"],
    filters: ["funcionario_id", "categoria"],
  },
};

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      "content-type": "application/json; charset=utf-8",
      "access-control-allow-origin": "*",
      "access-control-allow-methods": "GET, POST, PUT, DELETE, OPTIONS",
      "access-control-allow-headers": "content-type",
    },
  });
}

function uid() {
  return "id-" + Date.now().toString(36) + "-" + Math.random().toString(36).slice(2, 10);
}

function pick(body, cols) {
  const out = {};
  for (const c of cols) if (body[c] !== undefined) out[c] = body[c];
  return out;
}

async function handleApi(request, env) {
  if (request.method === "OPTIONS") return json({}, 204);
  if (!env.DB) return json({ error: "D1 não configurado: crie o binding DB no painel" }, 500);

  const url = new URL(request.url);
  const parts = url.pathname.split("/").filter(Boolean);
  const [table, id] = [parts[1], parts[2]];
  if (!TABLES[table]) return json({ error: "Recurso desconhecido: " + table }, 404);
  const cfg = TABLES[table];

  try {
    if (request.method === "GET" && !id) {
      let sql = `SELECT * FROM ${table} WHERE 1=1`;
      const args = [];
      for (const f of cfg.filters) {
        const v = url.searchParams.get(f);
        if (v) { sql += ` AND ${f} = ?`; args.push(v); }
      }
      sql += " ORDER BY created_at DESC LIMIT 500";
      const { results } = await env.DB.prepare(sql).bind(...args).all();
      return json(results || []);
    }

    if (request.method === "GET" && id) {
      const row = await env.DB.prepare(`SELECT * FROM ${table} WHERE id = ?`).bind(id).first();
      return row ? json(row) : json({ error: "Não encontrado" }, 404);
    }

    if (request.method === "POST") {
      const body = await request.json().catch(() => ({}));
      const data = pick(body, cfg.cols);
      if ((table === "funcionarios" || table === "escalas") && !data.nome) {
        return json({ error: "nome é obrigatório" }, 400);
      }
      const newId = body.id || uid();
      const cols = ["id", ...Object.keys(data)];
      const placeholders = cols.map(() => "?").join(", ");
      await env.DB.prepare(
        `INSERT INTO ${table} (${cols.join(", ")}) VALUES (${placeholders})`
      ).bind(newId, ...Object.values(data)).run();
      const row = await env.DB.prepare(`SELECT * FROM ${table} WHERE id = ?`).bind(newId).first();
      return json(row, 201);
    }

    if ((request.method === "PUT" || request.method === "PATCH") && id) {
      const body = await request.json().catch(() => ({}));
      const data = pick(body, cfg.cols);
      if (!Object.keys(data).length) return json({ error: "Nada para atualizar" }, 400);
      const set = Object.keys(data).map((c) => `${c} = ?`).join(", ");
      await env.DB.prepare(
        `UPDATE ${table} SET ${set}, updated_at = datetime('now') WHERE id = ?`
      ).bind(...Object.values(data), id).run();
      const row = await env.DB.prepare(`SELECT * FROM ${table} WHERE id = ?`).bind(id).first();
      return row ? json(row) : json({ error: "Não encontrado" }, 404);
    }

    if (request.method === "DELETE" && id) {
      await env.DB.prepare(`DELETE FROM ${table} WHERE id = ?`).bind(id).run();
      return json({ ok: true, id });
    }

    return json({ error: "Método não suportado" }, 405);
  } catch (e) {
    return json({ error: String(e && e.message ? e.message : e) }, 500);
  }
}

export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);
    if (url.pathname === "/api/health") {
      return json({ ok: true, db: Boolean(env.DB), time: new Date().toISOString() });
    }
    if (url.pathname === "/api" || url.pathname.startsWith("/api/")) {
      return handleApi(request, env);
    }
    // Arquivos estáticos (admin/, funcionario/)
    if (env.ASSETS) return env.ASSETS.fetch(request);
    return new Response("Static assets não configurados", { status: 500 });
  },
};
