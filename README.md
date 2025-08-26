# CloudFit – DevOps Starter

Projeto fictício para a startup **CloudFit**: infraestrutura mínima em AWS via Terraform, API Flask com rota `/status`, e pipeline GitHub Actions com testes e *deploy* **simulado**.

## 🎯 Objetivos
- Provisionar 1 instância (EC2) com SG liberando porta 80
- (Opcional) Criar 1 bucket S3
- API REST simples em Flask: `GET /status -> {"status": "ok"}`
- CI/CD com etapas: instalar deps, rodar testes, *deploy* (simulado)

## 🧪 Como rodar localmente (API)
```bash
python3 -m venv .venv
source .venv/bin/activate  # Windows: .venv\\Scripts\\activate
pip install -r api/requirements.txt
FLASK_APP=api/app.py flask run --port 5000
# Em outro terminal:
curl http://127.0.0.1:5000/status