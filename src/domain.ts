export type Role = 'FUNCIONARIO' | 'ADMINISTRADOR';
export type Profile = {id:string; nombre_visible:string; rol:Role};
export type Catalog = {id:string; nombre:string; activo:boolean; codigo?:string; capacidad?:number|null};
export type Lot = {id:string; codigo:string; especie_id:string; estanque_id:string; procedencia:string; fecha_siembra:string; cantidad_inicial:number; saldo_actual:number; estado:string; lote_origen_id:string|null; anulado_en?:string|null; motivo_anulacion?:string|null};
export type Movement = {id:string; tipo:string; lote_origen_id:string; fecha:string; creado_en:string; anulado_en?:string|null; motivo_anulacion?:string|null};
export type MovementDestination={id:string; movimiento_id:string; estanque_destino_id:string; lote_destino_id:string; cantidad:number};
export type Mortality = {id:string; lote_id:string; fecha:string; causa:string; cantidad:number};
export type Water = {id:string; estanque_id:string; medido_en:string; temperatura:number; ph:number; oxigeno_disuelto:number; amonio:number; nitritos:number; turbidez:number; estado_alerta:string};
export type Treatment = {id:string; estanque_id:string; lote_id:string|null; producto:string; cantidad:number|null; unidad:string|null; fecha:string};
export type Feed = {id:string; estanque_id:string; tipo_alimento_id:string; fecha:string; cantidad:number; unidad:string};
export type Maintenance = {id:string; entidad:"lote"|"estanque"; entidad_id:string; accion:string; responsable:string; motivo:string|null; antes:Record<string,unknown>; despues:Record<string,unknown>|null; creado_en:string};
export type Data = {historial_mantenimiento:Maintenance[];especies:Catalog[]; estanques:Catalog[]; tipos_alimento:Catalog[]; lotes:Lot[]; movimientos_lote:Movement[]; destinos_movimiento:MovementDestination[]; mortalidades:Mortality[]; mediciones_agua:Water[]; tratamientos:Treatment[]; suministros_alimento:Feed[]};
export const emptyData:Data={historial_mantenimiento:[],especies:[],estanques:[],tipos_alimento:[],lotes:[],movimientos_lote:[],destinos_movimiento:[],mortalidades:[],mediciones_agua:[],tratamientos:[],suministros_alimento:[]};
export const number=(n:number)=>n.toLocaleString('es-BO');
export const today=()=>new Intl.DateTimeFormat('en-CA',{timeZone:'America/La_Paz',year:'numeric',month:'2-digit',day:'2-digit'}).format(new Date());
export const dateLabel=(v:string)=>new Date(v.length===10?v+'T12:00:00-04:00':v).toLocaleString('es-BO',{timeZone:'America/La_Paz',dateStyle:'medium',...(v.length>10?{timeStyle:'short'}:{})});
export const waterFields = [
 {id:'temperatura',label:'Temperatura',unit:'°C',demo:[18,30]},
 {id:'ph',label:'pH',unit:'',demo:[6.5,8.5]},
 {id:'oxigeno_disuelto',label:'Oxígeno disuelto',unit:'mg/L',demo:[4,11]},
 {id:'amonio',label:'Amonio',unit:'mg/L',demo:[0,0.5]},
 {id:'nitritos',label:'Nitritos',unit:'mg/L',demo:[0,0.2]},
 {id:'turbidez',label:'Turbidez',unit:'NTU',demo:[0,15]},
] as const;
