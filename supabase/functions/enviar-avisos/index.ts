import {createClient} from 'https://esm.sh/@supabase/supabase-js@2.49.8';
import {crearManejador} from './handler.js';
Deno.serve(crearManejador({createClient,env:(n:string)=>Deno.env.get(n)}));
