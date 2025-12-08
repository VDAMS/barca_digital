
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"

const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req: Request) => {
    // Handle CORS
    if (req.method === 'OPTIONS') {
        return new Response('ok', { headers: corsHeaders })
    }

    try {
        const body = await req.json()
        const { plantName, date, time, workers, isSpot, routeUrl } = body

        if (!workers || !Array.isArray(workers)) {
            return new Response(
                JSON.stringify({ error: "Invalid or missing 'workers' array" }),
                { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
            )
        }

        // 1. Validate Configuration
        // TODO: Move these to Supabase Secrets for production (supabase secrets set TWILIO_ACCOUNT_SID=...)
        const TWILIO_ACCOUNT_SID = Deno.env.get('TWILIO_ACCOUNT_SID') ?? "";
        const TWILIO_AUTH_TOKEN = Deno.env.get('TWILIO_AUTH_TOKEN') ?? "";
        const TWILIO_PHONE_NUMBER = Deno.env.get('TWILIO_PHONE_NUMBER') ?? "";

        if (!TWILIO_ACCOUNT_SID || !TWILIO_AUTH_TOKEN || !TWILIO_PHONE_NUMBER) {
            console.log("Missing Twilio configuration. Simulating success.")
            return new Response(
                JSON.stringify({
                    success: true,
                    message: "Simulation: Configuration missing. Message would be sent here."
                }),
                { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
            )
        }

        // 2. Prepare Data
        const supervisorName = workers.find((w: any) => w.role === 'Supervisor' || w.role === 'Jefe de Faena')?.name || 'No asignado';
        let sendPromises: Promise<any>[] = [];
        const TEST_PHONE_NUMBER = '+56940554349'; // Test number for Supervisors and Drivers

        // 3. Send Message Logic
        if (isSpot) {
            // --- SPOT LOGIC: Send to EVERYONE ---
            console.log(`Processing SPOT notification for ${workers.length} workers.`);

            sendPromises = workers.map(async (worker: any) => {
                let phone = worker.phone;
                const role = worker.role ? worker.role.trim() : '';

                // Redirect logic for Spot
                if (role === 'Supervisor' || role === 'Jefe de Faena' || role === 'Conductor') {
                    phone = TEST_PHONE_NUMBER;
                }

                if (!phone) {
                    console.error(`Worker ${worker.name} has no phone number. Skipping.`);
                    return { success: false, worker: worker.name, error: "Missing phone number" };
                }

                // Format Phone
                phone = phone.replace(/[^\d+]/g, '');
                if (!phone.startsWith('+') && phone.length === 9 && phone.startsWith('9')) {
                    phone = '+56' + phone;
                } else if (!phone.startsWith('+')) {
                    phone = '+' + phone;
                }

                let messageBody = `👋 Hola, ${worker.name}.\n\n`
                messageBody += `Tienes una nueva oferta de servicio SPOT ⚡\n\n`
                messageBody += `🏭 Planta: ${plantName}\n`
                messageBody += `📅 Fecha: ${date}\n`
                messageBody += `⏰ Horario: ${time}\n`
                messageBody += `👷 Supervisor: ${supervisorName}\n\n`
                messageBody += `Por favor responde: ✅ ACEPTO o ❌ RECHAZO\n\n`
                messageBody += `⚠️ Si no respondes pronto, asumiremos que rechazas el servicio.`

                return sendMessage(worker.name, messageBody, TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN, TWILIO_PHONE_NUMBER, phone);
            });

        } else {
            // --- PLANNED LOGIC: Send to Supervisor AND Driver ---
            console.log(`Processing PLANNED notification.`);

            // A. Supervisor Notification
            const supervisor = workers.find((w: any) => {
                const role = w.role ? w.role.trim() : '';
                return role === 'Supervisor' || role === 'Jefe de Faena';
            });

            if (supervisor) {
                let phone = TEST_PHONE_NUMBER; // Redirect Supervisor to test number

                const workerList = workers
                    .map((w: any) => `🔸 ${w.name} (${w.role ? w.role.trim() : ''})`)
                    .join('\n');

                let messageBody = `👷‍♂️ Coordinación de Cuadrilla - Planificada\n\n`
                messageBody += `Hola ${supervisor.name}. Tienes un servicio programado en 🏭 ${plantName} para el 📅 ${date} a las ${time}.\n\n`
                messageBody += `Revisa tu nómina de trabajadores:\n${workerList}\n\n`

                if (routeUrl) {
                    messageBody += `🗺️ *Ruta Optimizada:* ${routeUrl}\n\n`
                }

                messageBody += `¿El equipo está listo?\n`
                messageBody += `✅ CONFIRMAR EQUIPO\n`
                messageBody += `❌ REPORTAR BAJA`

                sendPromises.push(sendMessage(supervisor.name, messageBody, TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN, TWILIO_PHONE_NUMBER, phone));
            } else {
                console.log("No supervisor found for planned crew.");
            }

            // B. Driver Notification
            const driver = workers.find((w: any) => {
                const role = w.role ? w.role.trim() : '';
                return role === 'Conductor';
            });

            if (driver) {
                let phone = TEST_PHONE_NUMBER; // Redirect Driver to test number

                let messageBody = `🚐 Coordinación de Transporte - Planificada\n\n`
                messageBody += `Hola ${driver.name}. Tienes un servicio programado.\n\n`
                messageBody += `🏭 Planta: ${plantName}\n`
                messageBody += `📅 Fecha: ${date}\n`
                messageBody += `⏰ Horario: ${time}\n`
                messageBody += `👷 Supervisor a cargo: ${supervisorName}\n\n`

                if (routeUrl) {
                    messageBody += `🗺️ *Ruta de Recogida:* ${routeUrl}\n\n`
                }

                messageBody += `Por favor confirma tu servicio:\n`
                messageBody += `✅ CONFIRMAR VIAJE\n`
                messageBody += `❌ RECHAZAR`

                sendPromises.push(sendMessage(driver.name, messageBody, TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN, TWILIO_PHONE_NUMBER, phone));
            } else {
                console.log("No driver found for planned crew.");
            }

            if (sendPromises.length === 0) {
                return new Response(
                    JSON.stringify({ success: false, message: "No supervisor or driver found for planned crew" }),
                    { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
                )
            }
        }

        const results = await Promise.all(sendPromises);

        return new Response(
            JSON.stringify({ success: true, results }),
            { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
        )

    } catch (error: any) {
        return new Response(
            JSON.stringify({ error: error.message || 'Unknown error' }),
            { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
        )
    }
})

// Helper function to send message
async function sendMessage(workerName: string, body: string, sid: string, token: string, from: string, to: string) {
    const twilioUrl = `https://api.twilio.com/2010-04-01/Accounts/${sid}/Messages.json`
    const formBody = new URLSearchParams({
        To: `whatsapp:${to}`,
        From: `whatsapp:${from}`,
        Body: body,
    })

    const response = await fetch(twilioUrl, {
        method: 'POST',
        headers: {
            'Authorization': `Basic ${btoa(`${sid}:${token}`)}`,
            'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: formBody,
    })

    if (!response.ok) {
        const errorData = await response.json();
        console.error(`Error sending to ${workerName}:`, errorData);
        return { success: false, worker: workerName, error: errorData };
    }
    return { success: true, worker: workerName };
}
