import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req: Request) => {
    if (req.method === 'OPTIONS') {
        return new Response('ok', { headers: corsHeaders })
    }

    try {
        const { messages } = await req.json()
        const userMessage = messages[messages.length - 1].content

        const apiKey = Deno.env.get('GEMINI_API_KEY')
        const supabaseUrl = Deno.env.get('SUPABASE_URL')
        const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')

        if (!apiKey || !supabaseUrl || !supabaseKey) {
            throw new Error('Configuration missing (GEMINI_API_KEY, SUPABASE_URL, or SERVICE_ROLE_KEY)')
        }

        const supabase = createClient(supabaseUrl, supabaseKey)

        // 1. Define Tools
        const tools = [
            {
                function_declarations: [
                    {
                        name: "get_employees",
                        description: "Get list of workers from 'tb_trabajadores'. Use ONLY when user asks WHO is available.",
                        parameters: {
                            type: "OBJECT",
                            properties: {
                                role: { type: "STRING", description: "Filter by role (e.g. 'Conductor')." },
                                location: { type: "STRING", description: "Filter by location (e.g. 'Laja')." }
                            }
                        }
                    },
                    {
                        name: "get_crew_metrics",
                        description: "Get current status of active crews from 'tb_cuadrillas'.",
                        parameters: {
                            type: "OBJECT",
                            properties: {
                                status: { type: "STRING", description: "Optional filter" }
                            }
                        }
                    },
                    {
                        name: "launch_crew_planner",
                        description: "Launch the UI Crew Planner. Use this when user asks to PLAN, CREATE, or SCHEDULE crews.",
                        parameters: {
                            type: "OBJECT",
                            properties: {
                                plant: { type: "STRING", description: "Plant name (e.g. 'Coronel', 'Laja'). Required." },
                                date: { type: "STRING", description: "YYYY-MM-DD format. Default to tomorrow if not specified." },
                                shift: { type: "STRING", description: "'Day' or 'Night' (Turno Dia/Noche)." },
                                quantity: { type: "INTEGER", description: "Number of crews to create." }
                            },
                            required: ["plant"]
                        }
                    },
                    {
                        name: "launch_batch_planner",
                        description: "Launch the Mass/Batch Planner (Canvas View). Use this when user asks to plan a RANGE of dates (e.g. 'next week', 'all month', 'from X to Y').",
                        parameters: {
                            type: "OBJECT",
                            properties: {
                                plant: { type: "STRING", description: "Plant name." },
                                start_date: { type: "STRING", description: "YYYY-MM-DD" },
                                end_date: { type: "STRING", description: "YYYY-MM-DD" },
                                shift: { type: "STRING", description: "'Day' or 'Night'" },
                                qty_per_day: { type: "INTEGER", description: "Crews per day" }
                            },
                            required: ["plant", "start_date"]
                        }
                    }
                ]
            }
        ]

        // 2. System Prompt
        const systemPrompt = `
    You are an AI Crew Planning Assistant for "Barca Digital".
    Current Date: ${new Date().toLocaleString('es-CL', { timeZone: 'America/Santiago' })}.
    
    CAPABILITIES:
    - **Orchestration**: 
      - 🚨 **PRIORITY RULE**: If request mentions "Semana" (Week), "Mes" (Month), "Días" (Plural), or a Range ("Lunes a Viernes"), you MUST use 'launch_batch_planner'.
      - Only if it's clearly for a "Single Day" or "Today/Tomorrow" (singular), use 'launch_crew_planner'.
    
    Process:
    1. Analyze intent.
    2. Call appropriate tool.
    3. If 'launch_crew_planner' is called, return action JSON immediately.
    
    OUTPUT FORMAT:
    - Return JSON. If action triggered, include "action" field.
    - Action Type for planner: "launch_planner".
    - Action Type for batch planner: "launch_batch_planner".
    `

        const initialBody = {
            contents: [
                {
                    role: 'user',
                    parts: [{ text: systemPrompt + "\n\nUser Question: " + userMessage }]
                }
            ],
            tools: tools,
            generationConfig: { temperature: 0.1 }
        }

        let currentResponse = await fetch(
            `https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent?key=${apiKey}`,
            {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(initialBody)
            }
        ).then(r => r.json())

        // Check for Tool Call
        let functionCall = currentResponse.candidates?.[0]?.content?.parts?.[0]?.functionCall
        let finalAction = null
        let responseText = ""

        // 3. Execution Loop
        if (functionCall) {
            console.log("Tool Triggered:", functionCall.name)
            let toolResult: any = {}

            if (functionCall.name === 'launch_crew_planner') {
                // SPECIAL CASE: ACTION TRIGGER (No DB query needed)
                finalAction = {
                    type: 'launch_planner',
                    parameters: functionCall.args
                }
                responseText = `¡Entendido! Abriendo el planificador inteligente para ${functionCall.args.plant}.`
                toolResult = { status: "launched" } // Dummy result to satisfy loop if we wanted to continue, but we essentially stop here.
            }
            else if (functionCall.name === 'launch_batch_planner') {
                // SPECIAL CASE: BATCH ACTION
                finalAction = {
                    type: 'launch_batch_planner',
                    parameters: functionCall.args
                }
                responseText = `¡Entendido! Abriendo el Planificador Masivo (Canvas) para ${functionCall.args.plant} desde ${functionCall.args.start_date}.`
                toolResult = { status: "launched_batch" }
            }
            else if (functionCall.name === 'get_employees') {
                // ... existing logic ...
                const args = functionCall.args
                let query = supabase.from('tb_trabajadores')
                    .select('nombres_trabajador, apellidos_trabajador, tb_cargo(nombre_cargo), tb_comunas(nombre_comuna)')

                const { data, error } = await query.limit(50)

                if (error) {
                    toolResult = { error: error.message }
                } else {
                    let filtered = data
                    if (args.role) filtered = filtered.filter((w: any) => w.tb_cargo?.nombre_cargo?.toLowerCase().includes(args.role.toLowerCase()))
                    if (args.location) filtered = filtered.filter((w: any) => w.tb_comunas?.nombre_comuna?.toLowerCase().includes(args.location.toLowerCase()))
                    toolResult = filtered.slice(0, 10)
                }
            }
            else if (functionCall.name === 'get_crew_metrics') {
                const { data, error } = await supabase.from('tb_cuadrillas').select('*', { count: 'exact', head: false }).limit(5)
                if (error) toolResult = { error: error.message }
                else toolResult = { total_crews: data.length, recent_crews: data }
            }

            // 4. Feed result back (Only if NOT an action trigger that ends conversation)
            // If we launched planner, we essentially just want to return the text confirmation + action.
            // But Gemini expects a function response to complete the turn.
            // Let's do a quick turn completion.

            const secondBody = {
                contents: [
                    {
                        role: 'user',
                        parts: [{ text: systemPrompt + "\n\nUser Question: " + userMessage }]
                    },
                    {
                        role: 'model',
                        parts: [{ functionCall: functionCall }]
                    },
                    {
                        role: 'function',
                        parts: [{
                            functionResponse: {
                                name: functionCall.name,
                                response: { result: toolResult }
                            }
                        }]
                    }
                ],
                tools: tools
            }

            currentResponse = await fetch(
                `https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent?key=${apiKey}`,
                {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify(secondBody)
                }
            ).then(r => r.json())

            // Update text if we didn't force it
            if (!responseText) {
                responseText = currentResponse.candidates?.[0]?.content?.parts?.[0]?.text
            }
        } else {
            responseText = currentResponse.candidates?.[0]?.content?.parts?.[0]?.text
        }

        const safeText = responseText || "Procesado."

        // Force JSON structure
        const responsePayload = {
            role: 'assistant',
            content: safeText,
            action: finalAction // Can be null or the planner action
        }

        return new Response(
            JSON.stringify(responsePayload),
            { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
        )

    } catch (error) {
        return new Response(
            JSON.stringify({
                role: 'assistant',
                content: 'Error: ' + (error as Error).message,
                action: null
            }),
            { headers: { ...corsHeaders, 'Content-Type': 'application/json' }, status: 200 }
        )
    }
})
