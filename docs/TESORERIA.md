# Tesorería (055)

Menú → Tesorería (`#tesoreria`). **Solo Directiva** y con conexión. La página no mueve dinero: anota lo que la Directiva ya recibió o gastó. No guarda comprobantes ni números de tarjeta o de cuenta.

| Pestaña | Para qué |
| --- | --- |
| Cobros | Inscripción, campamentos… con importe, fecha límite y a quiénes les toca |
| Integrantes | Lo que debe cada uno, sus pagos y el teléfono de su tutor |
| Parches | Encargos de las familias, lista de compras, compra y entrega |
| Gastos | En qué se gastó y de qué cobro salió |
| Reporte | Entró, se gastó y queda, por año, mes o cobro; descarga para Excel |

## Cobros y becas

- El nombre es único en el año. «Conquistadores y capitanes» toma a los inscritos al crear el cobro; quien entra después se agrega con «Editar».
- A quien ya pagó no se le puede quitar del cobro, y un cobro con pagos no se elimina: primero se anulan los pagos.
- Una beca baja lo que paga una persona en ese cobro y pide el motivo. Nunca queda por debajo de lo que ya pagó.

## Pagos

- Un pago puede repartirse entre varios cobros y encargos. Se propone primero lo que vence antes; abierto desde un cobro o encargo, empieza por ese.
- No puede pasar de lo que la persona debe.
- **Corregir** anula el pago anterior y guarda el nuevo en una sola operación. Lo anulado queda a la vista, con quién lo anuló, y no suma.
- Si la referencia ya está en otro pago, pregunta antes de guardar.

## Parches

Por comprar → Por entregar → Entregado. La lista de compras suma todo lo encargado, esté pagado o no. El precio queda fijo en cada encargo aunque después cambie en «Precios».

«Ya los compré» pasa a «Por entregar» los encargos que estaban en la lista. Si alguien cambió un encargo mientras tanto, no se guarda y se ve lo nuevo. Una compra se puede deshacer mientras no se haya entregado ninguno de sus parches.

El dinero de parches no es ganancia del club: en el reporte va aparte y no entra en «Queda».

## Reporte

Las cuotas de $10 entran solas como «Cuotas de reunión», en el mes de la reunión; no se vuelven a capturar. En el archivo de Excel cada hoja es un tema y los importes son números, listos para sumar.

## Quién ve dinero

Las cuentas son de menores. Desde 055:

- Los integrantes y consejeros no ven cuotas: ni en el perfil, ni en el calendario, ni la columna de cuota de los puntos por reunión. El servidor tampoco les envía quién pagó.
- El capitán solo conserva «Recibí $10» de su unidad, también sin señal.
- `cuotas_resumen` responde únicamente a Directiva.

Cada cambio queda en `privado.tesoreria_bitacora` con autor y fecha.
