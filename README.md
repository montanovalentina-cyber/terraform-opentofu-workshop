# Infrastructure as Code with Terraform and OpenTofu: A Practical Linux Lab

Taller académico de Desarrollo de Software, Universidad del Valle, sede Zarzal. Aprenderás a leer un plan, comprobar el recurso real, interpretar el estado y retirar lo creado. Git conserva la configuración y GitHub Actions comprueba su validez.

**Empieza por la [guía paso a paso](docs/workshop-guide.md).** Para preparar la demostración usa el [guion de 67 minutos](docs/instructor-runbook.md), la [hoja de comandos](docs/commands.md) y las [preguntas de defensa](docs/defensa.md).

## Inicio rápido

En Ubuntu 24.04 con Bash, Git, curl, unzip, certificados, sha256sum y acceso a Internet, abre la carpeta del proyecto y revisa el instalador antes de ejecutarlo.

```bash
cat scripts/install-linux.sh
bash scripts/install-linux.sh
export PATH="$HOME/.local/taller-iac/bin:$PATH"
bash scripts/check-prerequisites.sh
bash scripts/validate-terraform.sh
bash scripts/validate-opentofu.sh
```

Estos comandos preparan y validan. Para crear y destruir el recurso sigue las secciones 3 a 6 de la guía. Killercoda es temporal. Guarda los fuentes y evidencias permitidas fuera de la sesión.

| Ruta en terraform/ y opentofu/ | Verificación técnica |
|---|---|
| `local/` genera HTML con hashicorp/local 2.9.1 | Ciclo completo en Ubuntu 24.04.5 LTS ARM64 |
| `lab/` ejecuta Nginx con kreuzwerker/docker 4.7.0 | Ciclo completo en Killercoda con Ubuntu x86_64 y Docker 29.1.3. Prueba adicional desde macOS ARM64 |

Las cuatro combinaciones pasaron en GitHub Actions. Consulta la [ejecución verificada](https://github.com/montanovalentina-cyber/terraform-opentofu-workshop/actions/runs/49971844365). Se probaron Terraform 1.17.3 y OpenTofu 1.13.11. Para ejecutar Nginx se requiere un motor accesible y puertos libres. Consulta el [registro](docs/EXECUTION-LOG.md) para distinguir las pruebas locales de las externas.

## Mapa del repositorio

- `scripts/` contiene instalación, diagnóstico y validadores.
- `.github/workflows/` contiene la [validación automática](.github/workflows/iac-validation.yml).
- `docs/` incluye también [diagnóstico](docs/troubleshooting.md), [fuentes](docs/references.md) y [lista de evaluación](docs/assessment-checklist.md).
- `evidence/` explica [qué capturar](evidence/README.md) durante la práctica.
