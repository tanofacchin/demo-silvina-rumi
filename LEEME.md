# Sistema de pedidos: Silvina Rumi

## Archivos

| Archivo | Qué es |
|---|---|
| `index.html` | La página de inicio: productos, cómo pedir, mayoristas, nosotros, preguntas y contacto |
| `pedidos.html` | La tienda donde piden los clientes |
| `admin.html` | El panel del dueño: pedidos, clientes y mensajes |
| `redes.html` y `redes/` | El material para Instagram (flyers con sus textos), con acceso desde el panel |
| `config.js` | La configuración: WhatsApp y datos de Supabase |
| `datos.js` | Guarda y lee los pedidos. No hace falta tocarlo |
| `schema.sql` | Crea la base de datos en Supabase. Se corre una sola vez |

## Modo demo (como viene ahora)

Si `config.js` no tiene los datos de Supabase, todo funciona igual, pero los pedidos quedan guardados **solo en el navegador donde se hicieron**.
Sirve para mostrarlo: abrís `index.html`, hacés un pedido en la tienda y aparece en el panel del mismo navegador.
En el panel, el botón **"Cargar datos de ejemplo"** llena la base con clientes y pedidos ficticios para mostrarla. Ojo: **reemplaza** lo que haya.

## Ponerlo en funcionamiento real (unos 15 minutos)

1. Creá un proyecto gratis en supabase.com.
2. Andá a **SQL Editor**, pegá todo `schema.sql` y tocá **Run**.
3. En ese mismo editor, autorizá al dueño:
   `insert into duenos (email) values ('mail-del-dueno@...');`
4. En **Authentication > Users > Add user**, creá ese mismo email con una contraseña.
5. En **Authentication > Sign In / Providers**, desactivá "Allow new users to sign up".
6. En **Project Settings > API**, copiá la *Project URL* y la *anon public key* en `config.js`.
7. Subí `index.html`, `pedidos.html`, `admin.html`, `redes.html`, la carpeta `redes/`, `config.js` y `datos.js` a la carpeta principal del hosting (reemplazando WordPress) o a una carpeta de prueba como `/nueva/`.
8. Probalo: hacé un pedido en `pedidos.html`, entrá a `admin.html` con el email y la contraseña, y fijate que aparezca.

## Seguridad

- Cualquier persona puede **crear** pedidos, pero no puede leer los de nadie.
- Solo los emails que figuran en la tabla `duenos` pueden entrar al panel y ver los datos de los clientes.
- La *anon key* puede ir en `config.js` sin problema, porque es pública por diseño. **Nunca** pongas ahí la *service_role key*.

## Mensajes

Los mensajes se mandan **uno por uno desde WhatsApp**: cada botón abre la conversación con el texto ya escrito y vos tocás enviar.
Mandar mensajes automáticos y masivos requiere la API oficial de WhatsApp Business. Eso tiene costo por mensaje y necesita aprobación de Meta.
