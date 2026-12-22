# Comandos para Docker y archivos locales

Sigue la [guía](workshop-guide.md) para instalación, interpretación de resultados y selección de ruta. Ejecuta cada línea por separado. Revisa cada plan y responde `yes` solo si reconoces todos los cambios.

## Preparación desde la raíz

```bash
RAIZ=$PWD
cat scripts/install-linux.sh
bash scripts/install-linux.sh
export PATH="$HOME/.local/taller-iac/bin:$PATH"
bash scripts/check-prerequisites.sh
```

Selecciona **una** variable.

Docker con motor accesible y puertos libres

```bash
RUTA=lab
```

Archivo HTML sin servidor

```bash
RUTA=local
```

## Terraform

```bash
cd "$RAIZ/terraform/$RUTA"
pwd
cat versions.tf providers.tf variables.tf main.tf outputs.tf
```

```bash
terraform version
terraform fmt -recursive
terraform fmt -check -recursive
terraform init
terraform validate
```

```bash
terraform plan
```

```bash
terraform apply
```

```bash
terraform output
```

Solo Docker

```bash
nombre=$(terraform output -raw container_name)
url=$(terraform output -raw url)
docker ps --filter "name=^/$nombre$"
curl -fsS "$url" | grep '<title>'
```

Solo archivo

```bash
archivo=$(terraform output -raw path)
cat "$archivo"
```

Ambas rutas

```bash
terraform state list
terraform show
terraform plan
```

Solo archivo, sustitución controlada

```bash
cp -n terraform.tfvars.example terraform.tfvars
cat terraform.tfvars
terraform plan
```

```bash
terraform apply
terraform output
cat "$archivo"
```

Ambas rutas, tras revisar el alcance

```bash
terraform destroy
terraform state list
```

Solo Docker, se espera que falle la conexión

```bash
docker ps -a --filter "name=^/$nombre$"
curl --max-time 3 "$url"
```

Solo archivo

```bash
test ! -e "$archivo" && echo "Archivo eliminado"
rmdir generated/sitio generated
mv -n terraform.tfvars valores-locales.tfvars
```

## OpenTofu

```bash
cd "$RAIZ/opentofu/$RUTA"
pwd
cat versions.tf providers.tf variables.tf main.tf outputs.tf
```

```bash
tofu version
tofu fmt -recursive
tofu fmt -check -recursive
tofu init
tofu validate
```

```bash
tofu plan
```

```bash
tofu apply
```

```bash
tofu output
```

Solo Docker

```bash
nombre=$(tofu output -raw container_name)
url=$(tofu output -raw url)
docker ps --filter "name=^/$nombre$"
curl -fsS "$url" | grep '<title>'
```

Solo archivo

```bash
archivo=$(tofu output -raw path)
cat "$archivo"
```

Ambas rutas

```bash
tofu state list
tofu show
tofu plan
```

Solo archivo, sustitución controlada

```bash
cp -n terraform.tfvars.example terraform.tfvars
cat terraform.tfvars
tofu plan
```

```bash
tofu apply
tofu output
cat "$archivo"
```

Ambas rutas, tras revisar el alcance

```bash
tofu destroy
tofu state list
```

Solo Docker, se espera que falle la conexión

```bash
docker ps -a --filter "name=^/$nombre$"
curl --max-time 3 "$url"
```

Solo archivo

```bash
test ! -e "$archivo" && echo "Archivo eliminado"
rmdir generated/sitio generated
mv -n terraform.tfvars valores-locales.tfvars
```

## Revisión desde el clon

```bash
cd "$RAIZ"
git status
git log --oneline
git remote -v
```

```bash
bash scripts/validate-terraform.sh
bash scripts/validate-opentofu.sh
```
