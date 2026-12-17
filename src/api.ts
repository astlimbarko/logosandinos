import {createClient} from '@supabase/supabase-js';
import {emptyData,type Data,type Profile} from './domain';
const url=import.meta.env.VITE_SUPABASE_URL;
const key=import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY;
export const configured=!!(url&&key);
export const supabase=configured?createClient(url,key):null;
export async function login(username:string,password:string){
 if(!supabase)throw Error('Falta configurar el proyecto Supabase en el ambiente.');
 const u=username.trim().toLowerCase();
 if(!/^[a-z0-9._-]+$/.test(u)) throw Error('Nombre de usuario inválido.');
 const {error}=await supabase.auth.signInWithPassword({email:u+'@example.com',password});
 if(error)throw Error('Usuario o contraseña incorrectos, o cuenta de demo aún no habilitada.');
}
export async function getProfile(id:string):Promise<Profile>{
 if(!supabase)throw Error('Supabase no configurado.');
 const {data,error}=await supabase.from('perfiles').select('id,nombre_visible,rol').eq('id',id).single();
 if(error||!data)throw Error('El usuario no tiene un perfil habilitado para la demostración.');
 return data as Profile;
}
export async function loadData():Promise<Data>{
 if(!supabase)throw Error('Supabase no configurado.');
 const keys=Object.keys(emptyData) as (keyof Data)[];
 const result=await Promise.all(keys.map(async key=>{
   const {data,error}=await supabase!.from(key).select('*');
   if(error)throw Error(key+': '+error.message);
   return [key,data] as const;
 }));
 return Object.fromEntries(result) as Data;
}
export async function rpc(name:string,payload:Record<string,unknown>){
 if(!supabase)throw Error('Supabase no configurado.');
 const {data,error}=await supabase.rpc(name,payload);
 if(error)throw Error(error.message);
 return data;
}
